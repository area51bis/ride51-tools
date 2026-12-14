{ scripts/ride51-tools/patches/mads-crt.pas - Free Pascal's crt for MADS in RIDE51's build: MADS
  uses crt only for its messages' colors, and Free Pascal's breaks every line written at 80
  columns (also into a pipe: the IDE's), which splits a message with a file's whole path
  (-p) in two. This one takes the colors and writes nothing for them. }
unit crt;

interface

const
  Black = 0; Blue = 1; Green = 2; Cyan = 3; Red = 4; Magenta = 5; Brown = 6;
  LightGray = 7; DarkGray = 8; LightBlue = 9; LightGreen = 10; LightCyan = 11;
  LightRed = 12; LightMagenta = 13; Yellow = 14; White = 15;

procedure TextColor(Color: Byte);
procedure NormVideo;

implementation

procedure TextColor(Color: Byte);
begin
end;

procedure NormVideo;
begin
end;

end.
