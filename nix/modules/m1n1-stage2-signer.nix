# automatically sign the m1n1 stage 2 binary `m1n1/boot.bin`
#
# signing cannot happen inside the Nix build, so the signature is made
# when the bootloader installer runs, as root, during `nixos-rebuild
# switch/boot`
# 
# NOTE
#  - switching to a generation WITHOUT this module installs an unsigned
#    boot.bin and leaves the previous boot.bin.sig behind
#     - recover by switching back to a signed generation.
#  - if using m1n1 stage1 with secure boot, switching to
#    to a generation that signs with a different key will leave the system
#    unbootable
#
# install
# - setup this module
# - enroll an m1n1 stage 1 with secure boot enabled (TODO: link to docs once available)
# 
# uninstall
# - enroll an m1n1 stage 1 with secure boot disabled

{ config, lib, pkgs, ... }:

let
  cfg = config.boot.m1n1Stage2Signing;
  esp = config.boot.loader.efi.efiSysMountPoint;

  # unsigned stage 2
  unsigned = config.system.build.m1n1;

  sign = ''
    tmp="${esp}/m1n1/.stage2-sign.tmp"
    ${pkgs.coreutils}/bin/rm -rf "$tmp"
    ${pkgs.coreutils}/bin/mkdir -p "$tmp"
    ${pkgs.coreutils}/bin/install -p ${unsigned} "$tmp/boot.bin"
    ${pkgs.openssl}/bin/openssl pkeyutl -sign -inkey ${cfg.keyFile} -rawin -in "$tmp/boot.bin" -out "$tmp/boot.bin.sig"
    ${pkgs.openssl}/bin/openssl pkeyutl -verify -inkey ${cfg.keyFile} -rawin -in "$tmp/boot.bin" -sigfile "$tmp/boot.bin.sig"
    ${pkgs.coreutils}/bin/mv -f "$tmp/boot.bin" ${esp}/m1n1/boot.bin
    ${pkgs.coreutils}/bin/mv -f "$tmp/boot.bin.sig" ${esp}/m1n1/boot.bin.sig
    ${pkgs.coreutils}/bin/rm -rf "$tmp"
  '';
in
{
  options.boot.m1n1Stage2Signing = {
    enable = lib.mkEnableOption "signing the m1n1 stage 2 binary (m1n1/boot.bin)";


    keyFile = lib.mkOption {
      # dont leak the key into the store
      type = lib.types.str;
      default = "/var/lib/m1n1secureboot/stage2-signing.key";
      description = ''
        path of the private ed25519 openSSL key (unencrypted PEM, e.g.
        generated with `openssl genpkey -algorithm ed25519`) used to sign
        the m1n1 stage 2 binary. Must be a quoted string and must live
        outside the Nix store (e.g. "/var/lib/m1n1/"), readable by
        root only.
        THIS FILE *CANNOT* BE PASSWORD PROTECTED
        because of this, derriving this signing key from your ssh private key is
        not recommended.
      '';
    };

  };

  # install the same way asahi installs m1n1
  config = lib.mkIf (config.hardware.asahi.enable && cfg.enable) {
    boot.loader.grub.extraInstallCommands = sign;
    boot.loader.systemd-boot.extraInstallCommands = sign;
    boot.loader.limine.extraInstallCommands = sign;
  };
}

