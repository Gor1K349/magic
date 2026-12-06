"""Pinned local TripoSR inference. No cloud inference or native CUDA extension build."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import types

ROOT = Path(__file__).resolve().parent
CONFIG = json.loads((ROOT / "backend.json").read_text(encoding="utf-8"))
DATA = ROOT / "local"
SOURCE = DATA / "TripoSR"
os.environ["HF_HOME"] = str(DATA / "huggingface")
os.environ["U2NET_HOME"] = str(DATA / "rembg")


def digest(path):
    h = hashlib.sha256()
    with open(path, "rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            h.update(block)
    return h.hexdigest()


def check_source():
    if not (SOURCE / "tsr" / "system.py").is_file():
        raise RuntimeError("TripoSR source missing: run photo/setup.ps1")
    head = subprocess.check_output(["git", "-C", str(SOURCE), "rev-parse", "HEAD"], text=True).strip()
    if head != CONFIG["TripoSR"]:
        raise RuntimeError("TripoSR revision mismatch")
    dirty = subprocess.check_output(["git", "-C", str(SOURCE), "status", "--porcelain", "--untracked-files=no"], text=True)
    if dirty.strip():
        raise RuntimeError("TripoSR tracked source changed")


def cpu_marching_cubes(level, threshold):
    import numpy as np
    import torch
    from skimage.measure import marching_cubes
    vertices, faces, _, _ = marching_cubes(level.detach().cpu().numpy(), level=threshold)
    # Pinned MarchingCubeHelper reverses [2,1,0] after this call. skimage gives
    # array-axis order already; reverse here so the helper restores it exactly.
    return torch.from_numpy(np.ascontiguousarray(vertices[:, [2, 1, 0]])), torch.from_numpy(faces.astype(np.int64).copy())


def install_cpu_adapter():
    module = types.ModuleType("torchmcubes")
    module.marching_cubes = cpu_marching_cubes
    sys.modules["torchmcubes"] = module


def download_files(prepare=False):
    from huggingface_hub import hf_hub_download
    model = DATA / "model"
    model.mkdir(parents=True, exist_ok=True)
    for name in ("config.yaml", "model.ckpt"):
        cached = hf_hub_download("stabilityai/TripoSR", name, revision=CONFIG["Model"], local_files_only=not prepare)
        dest = model / name
        if not dest.exists():
            import shutil
            shutil.copyfile(cached, dest)
    dino = hf_hub_download("facebook/dino-vitb16", "config.json", revision=CONFIG["DINO"], local_files_only=not prepare)
    return model, Path(dino)


def doctor():
    import importlib.metadata as metadata
    import numpy as np
    import torch
    from PIL import Image
    import rembg
    import trimesh
    check_source()
    if sys.version_info[:2] != (3, 11):
        raise RuntimeError("Python 3.11 x64 is required")
    if not torch.cuda.is_available():
        raise RuntimeError("CUDA is unavailable; install the pinned Torch cu124 wheels and NVIDIA driver")
    # Non-symmetric test catches axis swaps in the CPU marching-cubes adapter.
    x, y, z = np.mgrid[:12, :18, :24]
    level = torch.tensor(((x - 5) / 3) ** 2 + ((y - 8) / 5) ** 2 + ((z - 11) / 8) ** 2 - 1, dtype=torch.float32)
    vertices, faces = cpu_marching_cubes(level, 0)
    restored = vertices[:, [2, 1, 0]]
    extent = restored.max(0).values - restored.min(0).values
    assert extent[0] < extent[1] < extent[2] and len(faces) > 0
    free, total = torch.cuda.mem_get_info()
    return {"Python": sys.version.split()[0], "Torch": torch.__version__, "GPU": torch.cuda.get_device_name(), "FreeVRAMMB": free // 1048576, "TotalVRAMMB": total // 1048576, "CPUExtractionAxisTest": True, "Packages": {key: metadata.version(key) for key in ("numpy", "Pillow", "trimesh", "rembg", "transformers", "scikit-image")}}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--prepare", action="store_true")
    parser.add_argument("--doctor", action="store_true")
    parser.add_argument("--image")
    parser.add_argument("--output")
    args = parser.parse_args()
    check_source()
    if args.doctor:
        print(json.dumps(doctor()))
        return
    import rembg
    import torch
    from PIL import Image, ImageOps
    import numpy as np
    model_dir, dino_path = download_files(args.prepare)
    if args.prepare:
        rembg.new_session("u2net")
        lock = {str(p.relative_to(DATA)): digest(p) for p in (model_dir / "config.yaml", model_dir / "model.ckpt", DATA / "rembg" / "u2net.onnx")}
        (DATA / "assets.json").write_text(json.dumps(lock, indent=2), encoding="utf-8")
        print("Local weights prepared; subsequent inference uses local files only.")
        return
    if not args.image or not args.output:
        parser.error("--image and --output required")
    lock_path = DATA / "assets.json"
    if not lock_path.is_file():
        raise RuntimeError("Model assets missing; run setup.ps1")
    for relative, expected in json.loads(lock_path.read_text(encoding="utf-8")).items():
        if digest(DATA / relative) != expected:
            raise RuntimeError("Model asset changed: " + relative)
    status = doctor()
    if status["FreeVRAMMB"] < CONFIG["MinimumFreeVRAMMB"]:
        raise RuntimeError("Not enough free VRAM: %s MB; need %s MB. Close GPU-heavy apps, then retry." % (status["FreeVRAMMB"], CONFIG["MinimumFreeVRAMMB"]))
    # Prevent pretrained submodules from contacting an unpinned model revision.
    import huggingface_hub
    def pinned_download(repo_id, filename, **kwargs):
        if repo_id == "facebook/dino-vitb16" and filename == "config.json":
            return str(dino_path)
        raise RuntimeError("Unexpected model dependency: " + repo_id + "/" + filename)
    huggingface_hub.hf_hub_download = pinned_download
    os.environ["HF_HUB_OFFLINE"] = "1"
    os.environ["TRANSFORMERS_OFFLINE"] = "1"
    sys.path.insert(0, str(SOURCE))
    install_cpu_adapter()
    from omegaconf import OmegaConf
    from tsr.system import TSR
    from tsr.utils import remove_background, resize_foreground
    Image.MAX_IMAGE_PIXELS = 16000000
    image = ImageOps.exif_transpose(Image.open(args.image))
    if image.width * image.height > 16000000:
        raise RuntimeError("Image exceeds 16 megapixels")
    image.thumbnail((1024, 1024))
    image = resize_foreground(remove_background(image, rembg.new_session("u2net")), 0.85)
    data = np.asarray(image).astype(np.float32) / 255.0
    image = Image.fromarray((255 * (data[:, :, :3] * data[:, :, 3:4] + (1 - data[:, :, 3:4]) * 0.5)).astype(np.uint8))
    image.save(Path(args.output).with_suffix(".input.png"))
    config = OmegaConf.load(model_dir / "config.yaml")
    OmegaConf.resolve(config)
    model = TSR(config)
    # Only tensor state dictionaries from the pinned model; no pickle object load.
    model.load_state_dict(torch.load(model_dir / "model.ckpt", map_location="cpu", weights_only=True))
    model.eval().to(CONFIG["Device"])
    model.renderer.set_chunk_size(CONFIG["ChunkSize"])
    print("Generating geometry", flush=True)
    with torch.inference_mode():
        scene = model([image], device=CONFIG["Device"])
        mesh = model.extract_mesh(scene, True, resolution=CONFIG["MeshResolution"])[0]
    mesh.export(args.output)
    print(json.dumps({"Mesh": str(args.output), "Vertices": len(mesh.vertices), "Faces": len(mesh.faces)}), flush=True)


if __name__ == "__main__":
    try:
        main()
    except Exception as exc:
        print("zero photo: " + str(exc), file=sys.stderr, flush=True)
        sys.exit(1)
