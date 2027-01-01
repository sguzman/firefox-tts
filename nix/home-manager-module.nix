{ self }:
{ config, lib, pkgs, ... }:
let
  cfg = config.programs.firefox-tts;
  packageSet = self.packages.${pkgs.stdenv.hostPlatform.system};
in {
  options.programs.firefox-tts = {
    enable = lib.mkEnableOption "Firefox TTS with the Nix-managed Piper host";
    profile = lib.mkOption {
      type = lib.types.str;
      default = "dev-edition-default";
      description = "Home Manager Firefox profile that receives Firefox TTS.";
    };
  };

  config = lib.mkIf cfg.enable {
    programs.firefox.profiles.${cfg.profile} = {
      extensions.packages = [ packageSet.firefox-tts ];
      settings."xpinstall.signatures.required" = false;
    };

    home.file.".mozilla/native-messaging-hosts/com.sguzman.firefox_tts.linux_piper.json".source =
      packageSet."native-messaging-manifest";
  };
}
