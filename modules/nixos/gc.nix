{ config, lib, pkgs, ... }:

let
  nixPackage = config.nix.package;
  # nix.gc.options is passed to nix-collect-garbage. That command can delete
  # generations older than a period, and nix-env can keep the last N
  # generations, but neither option keeps a generation when either limit
  # still applies. This script keeps a generation when it is among the
  # newest 7 or when it is at most 30 days old, then nix-gc collects the store.
  pruneGenerations = pkgs.writeShellApplication {
    name = "nix-prune-generations";
    runtimeInputs = [
      nixPackage
      pkgs.coreutils
      pkgs.findutils
      pkgs.gawk
    ];
    text = ''
      keep_count=7
      keep_seconds=$((30 * 24 * 60 * 60))
      now=$(date +%s)
      cutoff=$((now - keep_seconds))

      prune_profile() {
        local profile=$1
        local listing gen stamp current
        local -a gens=()
        local -a stamps=()
        local -a delete_gens=()
        local -A keep=()
        local i newest_start gen_time

        listing=$(nix-env --profile "$profile" --list-generations 2>/dev/null || true)
        if [ -z "$listing" ]; then
          return 0
        fi

        while IFS=$'\t' read -r gen stamp current; do
          [ -n "$gen" ] || continue
          gens+=("$gen")
          stamps+=("$stamp")
          if [ "$current" = "(current)" ]; then
            keep["$gen"]=1
          fi
        done < <(printf '%s\n' "$listing" | awk '{
          current = ""
          for (i = 4; i <= NF; i++) {
            if ($i ~ /current/) {
              current = "(current)"
            }
          }
          print $1 "\t" $2 " " $3 "\t" current
        }' | sort -n -k1,1)

        if [ "''${#gens[@]}" -eq 0 ]; then
          return 0
        fi

        newest_start=0
        if [ "''${#gens[@]}" -gt "$keep_count" ]; then
          newest_start=$(( ''${#gens[@]} - keep_count ))
        fi
        for ((i = newest_start; i < ''${#gens[@]}; i++)); do
          keep["''${gens[$i]}"]=1
        done

        for ((i = 0; i < ''${#gens[@]}; i++)); do
          gen_time=$(date -d "''${stamps[$i]}" +%s)
          if [ "$gen_time" -ge "$cutoff" ]; then
            keep["''${gens[$i]}"]=1
          fi
        done

        for ((i = 0; i < ''${#gens[@]}; i++)); do
          if [ -z "''${keep[''${gens[$i]}]:-}" ]; then
            delete_gens+=("''${gens[$i]}")
          fi
        done

        if [ "''${#delete_gens[@]}" -gt 0 ]; then
          echo "Removing generations from $profile: ''${delete_gens[*]}"
          nix-env --profile "$profile" --delete-generations "''${delete_gens[@]}"
        fi
      }

      walk_profiles() {
        local dir=$1
        local path link

        [ -d "$dir" ] && [ -r "$dir" ] || return 0

        shopt -s nullglob
        for path in "$dir"/*; do
          if [ -L "$path" ]; then
            link=$(readlink "$path" || true)
            case "$link" in
              *link*) prune_profile "$path" ;;
            esac
          elif [ -d "$path" ]; then
            walk_profiles "$path"
          fi
        done
      }

      # Same profile roots nix-collect-garbage --delete-older-than walks,
      # plus the XDG profile directories used by current Nix and Home Manager.
      walk_profiles /nix/var/nix/profiles
      walk_profiles /root/.local/state/nix/profiles
      for path in /home/*/.local/state/nix/profiles; do
        walk_profiles "$path"
      done
    '';
  };
in
{
  # Automatic GC stays on for every host. Generation retention cannot be
  # expressed with nix.gc.options alone, so the nix-gc service prunes first.
  nix.gc = {
    automatic = true;
    dates = "Mon *-*-* 00:00:00";
    options = "";
  };

  systemd.services.nix-gc = lib.mkIf config.nix.enable {
    path = [
      pruneGenerations
    ];
    script = lib.mkForce ''
      nix-prune-generations
      exec ${nixPackage.out}/bin/nix-collect-garbage ${config.nix.gc.options}
    '';
  };
}
