{
  description = "ULX3S blink example - ECP5 FPGA build and flash environment";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-24.11";
  };

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f {
        pkgs = import nixpkgs { inherit system; };
      });
    in
    {
      packages = forAllSystems ({ pkgs }: {
        default = pkgs.stdenv.mkDerivation {
          pname = "blink";
          version = "0.1.0";
          src = self;

          nativeBuildInputs = with pkgs; [
            yosys
            nextpnr
            trellis
          ];

          buildPhase = ''
            yosys blinky.ys
            nextpnr-ecp5 --85k --json blinky.json \
              --lpf ulx3s_v20.lpf \
              --textcfg ulx3s_out.config
            ecppack ulx3s_out.config ulx3s.bit
          '';

          installPhase = ''
            mkdir -p $out
            cp ulx3s.bit $out/
          '';
        };
      });

      apps = forAllSystems ({ pkgs }: {
        default = {
          type = "app";
          program = toString (pkgs.writeShellScript "flash-blink" ''
            ${pkgs.fujprog}/bin/fujprog ${self.packages.${pkgs.system}.default}/ulx3s.bit
          '');
        };
      });

      devShells = forAllSystems ({ pkgs }: {
        default = pkgs.mkShell {
          packages = with pkgs; [
            yosys
            nextpnr
            trellis
            fujprog
            verilator
            gnumake
          ];
        };
      });
    };
}
