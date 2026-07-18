# home/scripts.nix
# Repo assets (wallpapers/, dev-templates/) are referenced as Nix store paths,
# so the scripts work regardless of where the repo is cloned.
{ pkgs, ... }:

let

  # Screenshot utility: captures full screen or selected area, saves to ~/Pictures/Screenshots
  # with ISO timestamp, copies to clipboard, and sends desktop notification.
  # Usage: screenshot {select|full}
  screenshotScript = pkgs.writeShellScriptBin "screenshot" ''
    #!/usr/bin/env bash
    set -euo pipefail

    # Directory where screenshots will be saved
    SCREENSHOT_DIR="$HOME/Pictures/Screenshots"
    mkdir -p "$SCREENSHOT_DIR"

    # Filename with timestamp
    FILENAME="$SCREENSHOT_DIR/$(date +'%Y-%m-%d_%H-%M-%S').png"

    case "$1" in
      select)
        # slurp lets user select area, grim captures it
        # tee saves to file AND pipes to clipboard simultaneously
        grim -g "$(slurp)" -t png - | tee "$FILENAME" | wl-copy
        ;;
      full)
        # grim without -g captures entire screen
        grim -t png - | tee "$FILENAME" | wl-copy
        ;;
      *)
        echo "Usage: $0 {select|full}"
        exit 1
        ;;
    esac

    # Send a notification with the screenshot as the icon.
    # mako is already installed from your packages.nix
    notify-send "Screenshot Taken" "Saved as <i>$(basename "$FILENAME")</i> and copied to clipboard." -i "$FILENAME"
  '';

  # Active keyboard-layout indicator for Waybar.
  # Reads the layout directly from hyprctl, sidestepping waybar's broken
  # {short} XKB-registry lookup. All keyboards switch together, so the first
  # "active keymap" line is representative.
  kbLayoutScript = pkgs.writeShellScriptBin "kb-layout" ''
    #!/usr/bin/env bash
    # Maps hyprctl's "active keymap" full name (e.g. "English (UK)") to a
    # flag + short code. Case is matched on the description; specific regional
    # variants come before their generic language so e.g. Swiss German -> CH.
    km=$(hyprctl devices | grep -m1 "active keymap:" | sed 's/.*active keymap:[[:space:]]*//')
    case "$km" in
      # --- English variants ---
      *UK*)             echo "🇬🇧 GB" ;;
      *Canad*)          echo "🇨🇦 CA" ;;
      *Australia*)      echo "🇦🇺 AU" ;;
      *Brazil*)         echo "🇧🇷 BR" ;;
      *US*)             echo "🇺🇸 US" ;;
      # --- German / French regional (before the generic language) ---
      *Switzerland*|*Swiss*) echo "🇨🇭 CH" ;;
      *Austria*)        echo "🇦🇹 AT" ;;
      *German*)         echo "🇩🇪 DE" ;;
      *French*)         echo "🇫🇷 FR" ;;
      # --- Other European ---
      *Spanish*)        echo "🇪🇸 ES" ;;
      *Italian*)        echo "🇮🇹 IT" ;;
      *Portuguese*)     echo "🇵🇹 PT" ;;
      *Dutch*)          echo "🇳🇱 NL" ;;
      *Belgian*)        echo "🇧🇪 BE" ;;
      *Romanian*)       echo "🇷🇴 RO" ;;
      *Polish*)         echo "🇵🇱 PL" ;;
      *Czech*)          echo "🇨🇿 CZ" ;;
      *Slovak*)         echo "🇸🇰 SK" ;;
      *Hungarian*)      echo "🇭🇺 HU" ;;
      *Greek*)          echo "🇬🇷 GR" ;;
      *Turkish*)        echo "🇹🇷 TR" ;;
      *Swedish*)        echo "🇸🇪 SE" ;;
      *Norwegian*)      echo "🇳🇴 NO" ;;
      *Danish*)         echo "🇩🇰 DK" ;;
      *Finnish*)        echo "🇫🇮 FI" ;;
      *Icelandic*)      echo "🇮🇸 IS" ;;
      *Estonian*)       echo "🇪🇪 EE" ;;
      *Latvian*)        echo "🇱🇻 LV" ;;
      *Lithuanian*)     echo "🇱🇹 LT" ;;
      *Bulgarian*)      echo "🇧🇬 BG" ;;
      *Croatian*)       echo "🇭🇷 HR" ;;
      *Serbian*)        echo "🇷🇸 RS" ;;
      *Slovenian*)      echo "🇸🇮 SI" ;;
      *Ukrainian*)      echo "🇺🇦 UA" ;;
      *Russian*)        echo "🇷🇺 RU" ;;
      # --- Middle East / Asia ---
      *Hebrew*)         echo "🇮🇱 IL" ;;
      *Arabic*)         echo "🇸🇦 AR" ;;
      *Persian*)        echo "🇮🇷 IR" ;;
      *Japanese*)       echo "🇯🇵 JP" ;;
      *Korean*)         echo "🇰🇷 KR" ;;
      *Chinese*)        echo "🇨🇳 CN" ;;
      *Thai*)           echo "🇹🇭 TH" ;;
      *Vietnamese*)     echo "🇻🇳 VN" ;;
      *Indian*|*Hindi*) echo "🇮🇳 IN" ;;
      # --- Fallbacks ---
      *English*)        echo "🇬🇧 EN" ;;
      "")               echo "󰌌 ??" ;;
      *)                echo "󰌌 $(echo "$km" | cut -c1-2 | tr '[:lower:]' '[:upper:]')" ;;
    esac
  '';

  # Combined temperature display for Waybar
  waybarTempsScript = pkgs.writeShellScriptBin "waybar-temps" ''
    #!/usr/bin/env bash
    
    # Find CPU temperature from coretemp sensor
    CPU_TEMP="N/A"
    for sensor in /sys/class/hwmon/hwmon*/temp*_input; do
      if [ -f "$sensor" ]; then
        name_file="$(dirname "$sensor")/name"
        if [ -f "$name_file" ]; then
          name=$(cat "$name_file" 2>/dev/null)
          if [ "$name" = "coretemp" ]; then
            temp=$(cat "$sensor" 2>/dev/null)
            if [ -n "$temp" ]; then
              CPU_TEMP=$((temp / 1000))
              break
            fi
          fi
        fi
      fi
    done
    
    # Format output (CPU only)
    echo "🌡️ $CPU_TEMP°C"
  '';

  # Find temperature sensors script
  findTempSensors = pkgs.writeShellScriptBin "find-temp-sensors" ''
    #!/usr/bin/env bash
    echo "=== Finding all temperature sensors ==="
    echo
    
    echo "--- Hardware Monitor Sensors ---"
    for sensor in /sys/class/hwmon/hwmon*/temp*_input; do
      if [ -f "$sensor" ]; then
        name_file="$(dirname "$sensor")/name"
        if [ -f "$name_file" ]; then
          name=$(cat "$name_file" 2>/dev/null)
        else
          name="unknown"
        fi
        temp=$(cat "$sensor" 2>/dev/null)
        temp_c=$((temp / 1000))
        echo "$sensor -> $name: $temp_c°C"
      fi
    done
    
    echo
    echo "--- DRM Card Sensors ---"
    for sensor in /sys/class/drm/card*/device/hwmon/hwmon*/temp*_input; do
      if [ -f "$sensor" ]; then
        temp=$(cat "$sensor" 2>/dev/null)
        temp_c=$((temp / 1000))
        echo "$sensor -> GPU: $temp_c°C"
      fi
    done
  '';

  # Script to create ~/.env file with user prompts
  createEnvScript = pkgs.writeShellScriptBin "create-env" ''
    #!/usr/bin/env bash
    
    ENV_FILE="$HOME/.env"

    # The file will hold API keys -- make sure it (and the backup) is only
    # readable by the owner, regardless of the user's default umask.
    umask 077

    echo "Creating environment variables file at $ENV_FILE"
    echo "Press Enter to skip any variable you don't want to set."
    echo
    
    # Create or backup existing file
    if [ -f "$ENV_FILE" ]; then
      echo "Backing up existing $ENV_FILE to $ENV_FILE.backup"
      cp "$ENV_FILE" "$ENV_FILE.backup"
      chmod 600 "$ENV_FILE.backup"
    fi
    
    # Start with header
    cat > "$ENV_FILE" << 'EOF'
# User environment variables
# This file is sourced by bash and zsh on shell initialization
# Edit this file to add or modify environment variables

EOF
    # umask covers new files only; an overwritten pre-existing file keeps
    # its old (possibly world-readable) mode, so set it explicitly.
    chmod 600 "$ENV_FILE"

    # Prompt for each variable
    declare -A variables=(
      ["ANTHROPIC_API_KEY"]="Anthropic API key for Claude"
      ["OPENAI_API_KEY"]="OpenAI API key for GPT models"
      ["WEATHER_LOCATION"]="Default location for weather widget (e.g., London,UK)"
    )
    
    for var in "''${!variables[@]}"; do
      echo -n "Enter $var (''${variables[$var]}): "
      read -r value
      
      if [ -n "$value" ]; then
        echo "export $var=\"$value\"" >> "$ENV_FILE"
        echo "✓ Set $var"
      else
        echo "⏭ Skipped $var"
      fi
    done
    
    echo
    echo "Environment file created at $ENV_FILE"
    echo "Variables will be available in new shell sessions."
    echo "Run 'source ~/.env' to load them in the current session."
  '';

  # Weather widget script
  weatherScript = pkgs.writeShellScriptBin "waybar-weather" ''
    #!/usr/bin/env bash
    set -euo pipefail
    
    # Source environment variables
    if [ -f "$HOME/.env" ]; then
      source "$HOME/.env"
    fi
    
    # Default location (can be overridden in ~/.env)
    LOCATION="''${WEATHER_LOCATION:-London,UK}"
    
    # Weather API endpoint (using wttr.in - no API key needed)
    WEATHER_URL="https://wttr.in/$LOCATION?format=%t|%C|%p"
    
    # Fetch weather data with timeout
    if ! weather_data=$(curl -s --connect-timeout 5 --max-time 10 "$WEATHER_URL" 2>/dev/null); then
      echo "🌡️ N/A"
      exit 0
    fi
    
    # Parse response: temperature|condition|precipitation
    IFS='|' read -r temp condition precip <<< "$weather_data"
    
    # Weather condition icons
    case "$condition" in
      *"Clear"*|*"Sunny"*) icon="☀️" ;;
      *"Partly cloudy"*) icon="⛅" ;;
      *"Cloudy"*|*"Overcast"*) icon="☁️" ;;
      *"Rain"*|*"Drizzle"*) icon="🌧️" ;;
      *"Snow"*) icon="🌨️" ;;
      *"Thunder"*) icon="⛈️" ;;
      *"Fog"*|*"Mist"*) icon="🌫️" ;;
      *) icon="🌤️" ;;
    esac
    
    # Format output
    if [ "$precip" != "0.0mm" ] && [ -n "$precip" ]; then
      echo "$icon $temp | Rain: $precip"
    else
      echo "$icon $temp"
    fi
  '';

  # Random wallpaper rotation script.
  # The wallpapers ship with the built system (Nix store path), so the script
  # works no matter where the repo is cloned; adding a wallpaper means adding
  # the file to wallpapers/ and rebuilding.
  wallpaperRotateScript = pkgs.writeShellScriptBin "wallpaper-rotate" ''
    #!/usr/bin/env bash
    set -euo pipefail

    WALLPAPER_DIR="${../wallpapers}"

    # Check if wallpaper directory exists
    if [ ! -d "$WALLPAPER_DIR" ]; then
      echo "Error: Wallpaper directory $WALLPAPER_DIR not found"
      exit 1
    fi

    # Get all image files (png, jpg, jpeg) from wallpaper directory
    WALLPAPERS=()
    while IFS= read -r -d $'\0' file; do
      WALLPAPERS+=("$file")
    done < <(${pkgs.findutils}/bin/find "$WALLPAPER_DIR" -type f \( -iname "*.png" -o -iname "*.jpg" -o -iname "*.jpeg" \) -print0)

    # Check if any wallpapers found
    if [ ''${#WALLPAPERS[@]} -eq 0 ]; then
      echo "Error: No wallpaper files found in $WALLPAPER_DIR"
      exit 1
    fi

    # Select random wallpaper
    RANDOM_INDEX=$(($RANDOM % ''${#WALLPAPERS[@]}))
    SELECTED_WALLPAPER="''${WALLPAPERS[$RANDOM_INDEX]}"

    echo "Setting wallpaper to: $(basename "$SELECTED_WALLPAPER")"

    # Set wallpaper using awww
    ${pkgs.awww}/bin/awww img "$SELECTED_WALLPAPER" --transition-type grow --transition-pos center --transition-duration 2
  '';


  # Development environment initialization script.
  # Templates ship with the built system (Nix store path), so dev-init works
  # no matter where the repo is cloned; template changes need a rebuild.
  devInitScript = pkgs.writeShellScriptBin "dev-init" ''
    #!/usr/bin/env bash
    set -euo pipefail

    TEMPLATE_DIR="${../dev-templates}"
    
    # Show usage if no arguments
    if [ $# -eq 0 ]; then
      echo "🚀 Development Environment Initializer"
      echo
      echo "Usage: dev-init <template>"
      echo
      echo "Available templates:"
      if [ -d "$TEMPLATE_DIR" ]; then
        for template in "$TEMPLATE_DIR"/*; do
          if [ -d "$template" ]; then
            template_name=$(basename "$template")
            echo "  📦 $template_name"
          fi
        done
      else
        echo "  ❌ Template directory not found: $TEMPLATE_DIR"
      fi
      echo
      echo "Examples:"
      echo "  dev-init python-ml    # Initialize Python ML environment"
      echo "  dev-init python-web   # Initialize Python web environment"
      echo "  dev-init nodejs       # Initialize Node.js environment"
      exit 0
    fi

    TEMPLATE="$1"
    TEMPLATE_PATH="$TEMPLATE_DIR/$TEMPLATE"

    # Check if template exists
    if [ ! -d "$TEMPLATE_PATH" ]; then
      echo "❌ Template '$TEMPLATE' not found"
      echo "Available templates:"
      for template in "$TEMPLATE_DIR"/*; do
        if [ -d "$template" ]; then
          template_name=$(basename "$template")
          echo "  📦 $template_name"
        fi
      done
      exit 1
    fi

    # Check if flake.nix already exists
    if [ -f "flake.nix" ]; then
      echo "⚠️  flake.nix already exists in current directory"
      echo -n "Overwrite? (y/N): "
      read -r response
      if [[ ! "$response" =~ ^[Yy]$ ]]; then
        echo "Cancelled"
        exit 0
      fi
    fi

    # Copy template files (chmod: files copied out of the Nix store are
    # read-only, but the project's flake.nix should be editable)
    echo "📋 Copying template '$TEMPLATE'..."
    cp "$TEMPLATE_PATH/flake.nix" .
    chmod u+w flake.nix

    # Create .envrc for direnv
    echo "📝 Creating .envrc..."
    echo "use flake" > .envrc

    # Allow direnv to load the environment
    echo "🔄 Allowing direnv..."
    direnv allow

    echo "✅ Development environment initialized!"
    echo "💡 Run 'nix develop' or just 'cd .' to enter the environment"
    
    # Show what was created
    echo
    echo "Created files:"
    echo "  📄 flake.nix (development environment)"
    echo "  📄 .envrc (direnv configuration)"
    echo
    echo "The environment will automatically load when you enter this directory."
  '';
  
in
{
  # Add the script package to your user's profile
  home.packages = [
    screenshotScript
    findTempSensors
    waybarTempsScript
    kbLayoutScript
    createEnvScript
    wallpaperRotateScript
    weatherScript
    devInitScript
  ];
}