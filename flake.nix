{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
  };

  outputs = {
    self,
    nixpkgs,
  }: (
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        overlays = [
          (
            final: prev: {
              grcov = prev.grcov.overrideAttrs (oldAttrs: {
                patches = oldAttrs.patches or [] ++ [./0001-Remove-use-of-GcovFunction-end_line.patch];
              });
            }
          )
        ];
      };

      tests = llvmVersion: let
        llvm = toString llvmVersion;

        stdenv = pkgs."llvmPackages_${llvm}".stdenv;

        executable = stdenv.mkDerivation {
          name = "test-${llvm}";
          src = ./src;
          buildPhase = ''
            clang --coverage -o test ./test.c
          '';
          installPhase = ''
            mkdir -p $out
            cp test-test.gcno $out
            cp test $out
          '';
        };

        coverage-data = stdenv.mkDerivation {
          name = "test-coverage-${llvm}";
          src = pkgs.emptyDirectory;
          GCOV_PREFIX = "coverage";
          GCOV_PREFIX_STRIP = 2;
          buildPhase = ''
            mkdir $GCOV_PREFIX
            cp ${executable}/test-test.gcno $GCOV_PREFIX
            ${executable}/test
          '';
          installPhase = ''
            cp -r coverage $out
          '';
        };

        coverage-report = stdenv.mkDerivation {
          name = "test-report-${llvm}.json";
          src = coverage-data;
          nativeBuildInputs = with pkgs; [
            grcov
          ];
          buildPhase = ''
            grcov --llvm -t covdir . > report.json
          '';
          installPhase = ''
            cp report.json $out
          '';
        };
      in {
        "executable-${llvm}" = executable;
        "coverage-data-${llvm}" = coverage-data;
        "coverage-report-${llvm}" = coverage-report;
      };

      for-llvm_19 = tests 19;
      for-llvm_20 = tests 20;
    in {
      packages.${system} = for-llvm_19 // for-llvm_20;

      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [
          grcov
          jq
        ];
      };

      formatter.${system} = pkgs.alejandra;
    }
  );
}
