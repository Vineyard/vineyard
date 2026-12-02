{
  # Last version to still carry pygtk2
  inputs.nixpkgs.url = "https://channels.nixos.org/nixos-21.11-small/nixexprs.tar.xz";

  outputs = { self, nixpkgs }: let
    systems = [ "x86_64-linux" "aarch64-linux" ];
    forAllSystemsWithPkgs = f: lib.genAttrs systems (system: f {
      inherit system;
      pkgs = nixpkgs.legacyPackages.${system};
    });
    lib = nixpkgs.lib;

    vineyardVersion = builtins.head (builtins.tail (lib.splitString " " (
      builtins.head (lib.splitString "\n" (lib.readFile ./ChangeLog))
    )));

    mkPyPackages = pkgs: pkgs.python2Packages.overrideScope (
      final: prev: {
        pygtk = prev.pygtk.override {
          libglade = pkgs.gnome2.libglade;
        };
      }
    );
    mkVineyard = pkgs: let
      pyPackages = mkPyPackages pkgs;
    in pyPackages.buildPythonApplication {
      pname = "vineyard";
      version = vineyardVersion;

      propagatedBuildInputs = [ ];

      src = ./.;
      build-system = with pyPackages; [ setuptools ];

      dependencies = with pyPackages; [
        pygtk
        pygobject2
        pkgs.cabextract
        pkgs.icoutils
        pkgs.winetricks
        pkgs.unzip
      ];

      meta = {
        mainProgram = "vineyard-preferences";
        homepage = "https://vineyardproject.org";
        description = "Easy to use Wine configuration program and utility library";
        license = lib.licenses.lgpl2;
      };
    };

  in {
    packages = forAllSystemsWithPkgs ({ pkgs, system }: {
      default = self.packages.${system}.vineyard;
      vineyard = mkVineyard pkgs;
      python = (mkPyPackages pkgs).python.withPackages (ps: with ps; [
        pygtk pygobject2
      ]);
    });

    devShells = forAllSystemsWithPkgs ({ pkgs, system }: {
      default = pkgs.mkShell {
        packages = with self.packages.${system}; [
          vineyard
          python
        ];
      };
    });
  };
}
