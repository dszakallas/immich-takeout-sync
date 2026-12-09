{
  description = "Google Photos Takeout to Immich synchronization service";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
    }:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = nixpkgs.legacyPackages.${system};

        immich-takeout-sync = pkgs.buildGoModule rec {
          pname = "immich-takeout-sync";
          version = "latest";
          src = pkgs.lib.cleanSource ./.;


          # +generated nix-hash .#immich-takeout-sync.goModules
          vendorHash = "sha256-VWn4rK4jTpACzpffEWP8qWW1Rb5N4adv97A3xgnH7dI=";

          ldflags = [
            "-s"
            "-w"
            "-X github.com/dszakallas/immich-takeout-sync/cmd.Version=${version}"
          ];

          env.CGO_ENABLED = 0;
          subPackages = [ "." ];
        };

        dockerImage = pkgs.dockerTools.buildLayeredImage {
          name = "immich-takeout-sync";
          tag = immich-takeout-sync.version;
          contents = [
            immich-takeout-sync
            pkgs.immich-go
            pkgs.cacert
            pkgs.tzdata
          ];
          config = {
            Entrypoint = [ "${immich-takeout-sync}/bin/immich-takeout-sync" ];
            Cmd = [ "sync" ];
            Env = [
              "SSL_CERT_FILE=${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt"
              "IMMICH_GO_BIN=${pkgs.immich-go}/bin/immich-go"
            ];
            Volumes = {
              "/data" = { };
              "/scratch" = { };
            };
          };
        };
      in
      {
        packages = {
          default = immich-takeout-sync;
          immich-takeout-sync = immich-takeout-sync;
          takeout-sync = immich-takeout-sync;
          inherit dockerImage;
        };

        dockerImages = {
          immich-takeout-sync = dockerImage;
          takeout-sync = dockerImage;
          default = dockerImage;
        };
      }
    );
}
