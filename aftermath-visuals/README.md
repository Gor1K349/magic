# Aftermath Visuals 0.1.0

�⤥��� ������� �㭪樨 ��� Aftermath, Place `112237800564065`, ��䨫� build `353`.
�� ���������� � ���㠫�묨 �㭪�ﬨ; ��ࠢ����� Players ESP � Infinity Stamina � �� �室��.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Gor1K349/magic/main/aftermath-visuals/script.luau"))()
```

- **Hide leaves** ��뢠�� BasePart � ������ Leaf/Leaves � �஢�७��� ������ ��ॢ쥢.
  �⢮�� � �⮫�������� �� ����������.
- **Hide bushes** ��뢠�� ��⠫� � `world_assets.StaticObjects.Bushes` � `Foliage`.
- **Zoom** ����砥� ������� FOV (15-100); ����� ���祭�� - ᨫ쭥� �ਡ�������.
- **RightAlt** �����뢠�� ��� ��뢠�� ����. X ��������� �⪫�砥� �ਯ�.

�� ����᪥ ��� �몫�祭�. �ᯮ������ `LocalTransparencyModifier`, ��ꥪ�� �� 㤠������.
��ࠡ��뢠���� ����� ����騥�� ��⠫�. �⪫�祭��, X � ������ �����
����⠭�������� ��࠭�� ���祭��, �᫨ �� �� �ᯥ� �������� ��㣮� �ਯ�.
����� ��࠭�� ᢮� ������ � ���ࠢ�����; �� ����� ⮫쪮 FOV.

��� �������⨪� � GUI ���� BindableFunction `Command`: `Invoke("Inspect")`,
`Invoke("Leaves", true/false)`, `Invoke("Bushes", true/false)`,
`Invoke("Zoom", true/false)`, `Invoke("FOV", number)`, `Invoke("Stop")`.
�� �� �㭪樨 �ᯮ����� ������ ����䥩�.

## �஢�ઠ � build 353

� �������񭭮� ������ �믮���� ��� ���� � UI ��ࠡ��稪�� �१ Command.
��ਯ� ��� 1670 ��⠫�� ����� � 542 ��⠫� ���⮢. �� 20 ��ࠧ�� �஢�७�
���⨥ �१ LocalTransparencyModifier=1, ����⠭������� ��室��� ���祭��
� ��࠭���� CanCollide. ����� ��諠 横� FOV 95  40  95.
��᫥ ��� �� ०��� �몫�祭�. ������� ��࠭� � `verification.json`.
�஢�७� ���祭�� ᢮��� � ������; ����ࠦ���� �� ��࠭� �⤥�쭮 �� �஢��﫮��.
