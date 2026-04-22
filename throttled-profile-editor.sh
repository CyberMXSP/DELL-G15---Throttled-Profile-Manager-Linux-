#!/bin/bash
# =============================================================
# G15 Command Center — YAD Edition
# Dell G15 5530 · i5-13450HX · RTX 3050 6GB · CachyOS
# =============================================================

CONFIG_FILE="/etc/throttled.conf"
ICON="/home/cybermx/scripts/alienware.png"
PREFS_FILE="$HOME/.config/g15_command_center.conf"

# ===== DEFAULTS PARA i5-13450HX =====
DEFAULT_GAMER_PL1=60
DEFAULT_GAMER_PL2=80
DEFAULT_GAMER_TEMP=95
DEFAULT_WORK_PL1=45
DEFAULT_WORK_PL2=60
DEFAULT_WORK_TEMP=85

# ===== CSS GLOBAL (tema escuro gamer) =====
YAD_CSS='
* {
  font-family: "JetBrains Mono", "Noto Sans", sans-serif;
}
window {
  background-color: #0f0f1a;
  color: #e0e0f0;
}
label {
  color: #c0c0e0;
  font-size: 13px;
}
button {
  background-color: #1a1a2e;
  color: #7eb8f7;
  border: 1px solid #2a2a4a;
  border-radius: 6px;
  padding: 6px 18px;
  font-size: 13px;
}
button:hover {
  background-color: #22224a;
  border-color: #4a6fa5;
}
entry {
  background-color: #1a1a2e;
  color: #e0e0f0;
  border: 1px solid #2a2a4a;
  border-radius: 4px;
  caret-color: #7eb8f7;
}
scale trough {
  background-color: #1a1a2e;
}
scale highlight {
  background-color: #185FA5;
}
.list-view {
  background-color: #12122a;
  color: #c0c0e0;
}
.list-view:selected {
  background-color: #185FA5;
  color: #ffffff;
}
separator {
  background-color: #2a2a4a;
}
'

export YAD_OPTIONS="--window-icon=$ICON"

CSS_FILE=$(mktemp /tmp/g15_yad_XXXXXX.css)
echo "$YAD_CSS" > "$CSS_FILE"
export GTK_CSS_FILE="$CSS_FILE"

restore_gtk_css() {
  if [[ -f "$HOME/.config/gtk-3.0/gtk.css.g15bak" ]]; then
    mv "$HOME/.config/gtk-3.0/gtk.css.g15bak" "$HOME/.config/gtk-3.0/gtk.css"
  fi
  rm -f "$CSS_FILE"
}

apply_gtk_css() {
  if [[ -d "$HOME/.config/gtk-3.0" ]]; then
    cp "$HOME/.config/gtk-3.0/gtk.css" "$HOME/.config/gtk-3.0/gtk.css.g15bak" 2>/dev/null
    echo "$YAD_CSS" > "$HOME/.config/gtk-3.0/gtk.css"
  fi
}

trap restore_gtk_css EXIT

# ===== PERFIL DE ENERGIA =====
set_power_profile() {
  local MODE=$1
  if ! command -v powerprofilesctl >/dev/null 2>&1; then
    return
  fi
  systemctl is-active --quiet power-profiles-daemon || \
    systemctl start power-profiles-daemon 2>/dev/null
  powerprofilesctl set "$MODE" 2>/dev/null
}

# ===== CARREGAR PREFERÊNCIAS =====
load_prefs() {
  [[ -f "$PREFS_FILE" ]] && source "$PREFS_FILE"
  GAMER_PL1=${GAMER_PL1:-$DEFAULT_GAMER_PL1}
  GAMER_PL2=${GAMER_PL2:-$DEFAULT_GAMER_PL2}
  GAMER_TEMP=${GAMER_TEMP:-$DEFAULT_GAMER_TEMP}
  WORK_PL1=${WORK_PL1:-$DEFAULT_WORK_PL1}
  WORK_PL2=${WORK_PL2:-$DEFAULT_WORK_PL2}
  WORK_TEMP=${WORK_TEMP:-$DEFAULT_WORK_TEMP}
}

# ===== SALVAR PREFERÊNCIAS =====
save_prefs() {
  mkdir -p "$(dirname "$PREFS_FILE")"
  cat > "$PREFS_FILE" <<EOF
GAMER_PL1=$GAMER_PL1
GAMER_PL2=$GAMER_PL2
GAMER_TEMP=$GAMER_TEMP
WORK_PL1=$WORK_PL1
WORK_PL2=$WORK_PL2
WORK_TEMP=$WORK_TEMP
EOF
}

# ===== VALIDAR NÚMERO =====
is_valid_number() {
  local val=$1 min=$2 max=$3
  [[ "$val" =~ ^[0-9]+$ ]] && (( val >= min && val <= max ))
}

# ===== APLICAR PERFIL =====
apply_profile() {
  local PL1=$1 PL2=$2 TEMP=$3 LABEL=${4:-"Perfil"} ENERGY_MODE=${5:-""}

  if ! is_valid_number "$PL1" 10 85; then
    yad --error --title="Erro de Validação" --width=340 \
      --text="<b>PL1 inválido:</b> '${PL1}'\nUse um valor entre <b>10</b> e <b>85 W</b>."
    return 1
  fi
  if ! is_valid_number "$PL2" 10 100; then
    yad --error --title="Erro de Validação" --width=340 \
      --text="<b>PL2 inválido:</b> '${PL2}'\nUse um valor entre <b>10</b> e <b>100 W</b>."
    return 1
  fi
  if ! is_valid_number "$TEMP" 60 100; then
    yad --error --title="Erro de Validação" --width=340 \
      --text="<b>Temperatura inválida:</b> '${TEMP}'\nUse um valor entre <b>60</b> e <b>100 °C</b>."
    return 1
  fi
  if (( PL2 < PL1 )); then
    yad --error --title="Erro de Validação" --width=340 \
      --text="PL2 <b>(${PL2}W)</b> não pode ser menor que PL1 <b>(${PL1}W)</b>."
    return 1
  fi

  local TMPSCRIPT
  TMPSCRIPT=$(mktemp /tmp/g15_apply.XXXXXX.sh)
  cat > "$TMPSCRIPT" <<SCRIPT
#!/bin/bash
set -e
sed -i '/^\[AC\]/,/^\[/ s/^PL1_Tdp_W:.*/PL1_Tdp_W: ${PL1}/' "$CONFIG_FILE"
sed -i '/^\[AC\]/,/^\[/ s/^PL2_Tdp_W:.*/PL2_Tdp_W: ${PL2}/' "$CONFIG_FILE"
sed -i '/^\[AC\]/,/^\[/ s/^Trip_Temp_C:.*/Trip_Temp_C: ${TEMP}/' "$CONFIG_FILE"
sed -i '/^\[AC\]/,/^\[/ s/^PL2_Duration_S:.*/PL2_Duration_S: 2/' "$CONFIG_FILE"
systemctl restart throttled
SCRIPT
  chmod 700 "$TMPSCRIPT"

  (
    echo "10"; sleep 0.3
    echo "40"; sleep 0.3
    echo "70"; sleep 0.3
    echo "100"
  ) | yad --progress \
    --title="Aplicando perfil..." \
    --text="  Configurando throttled para <b>${LABEL}</b>..." \
    --percentage=0 --auto-close --no-buttons --width=380 &

  if pkexec bash "$TMPSCRIPT"; then
    rm -f "$TMPSCRIPT"

    local ENERGY_LABEL="inalterado"
    if [[ -n "$ENERGY_MODE" ]]; then
      set_power_profile "$ENERGY_MODE"
      ENERGY_LABEL="$ENERGY_MODE"
    fi

    yad --info \
      --title="G15 Command Center" \
      --window-icon="$ICON" \
      --width=360 \
      --image="dialog-ok" \
      --button="Fechar:0" \
      --text="<b>✔  Perfil aplicado com sucesso!</b>\n\n\
<span color='#7eb8f7'>● Modo:</span>       <b>${LABEL}</b>\n\
<span color='#7eb8f7'>● PL1 (base):</span>  <b>${PL1} W</b>\n\
<span color='#7eb8f7'>● PL2 (boost):</span> <b>${PL2} W</b>\n\
<span color='#7eb8f7'>● Temp máx:</span>    <b>${TEMP} °C</b>\n\
<span color='#7eb8f7'>● Energia:</span>     <b>${ENERGY_LABEL}</b>\n\n\
<span color='#6a6a8a'>throttled reiniciado com sucesso.</span>"
  else
    local EXIT_CODE=$?
    rm -f "$TMPSCRIPT"
    yad --error \
      --title="Falha ao Aplicar" \
      --width=380 \
      --text="<b>❌ Erro ao aplicar o perfil</b> (código <b>${EXIT_CODE}</b>)\n\n\
Verifique:\n\
  • throttled está instalado?\n\
  • Arquivo <tt>${CONFIG_FILE}</tt> existe?\n\
  • Serviço ativo: <tt>systemctl status throttled</tt>"
    return 1
  fi
}

# ===== STATUS CPU + GPU =====
show_status() {
  local PL1 PL2 TEMP SVC ENERGY
  PL1=$(grep -A20 '^\[AC\]' "$CONFIG_FILE" 2>/dev/null | grep 'PL1_Tdp_W'   | head -1 | awk '{print $2}')
  PL2=$(grep -A20 '^\[AC\]' "$CONFIG_FILE" 2>/dev/null | grep 'PL2_Tdp_W'   | head -1 | awk '{print $2}')
  TEMP=$(grep -A20 '^\[AC\]' "$CONFIG_FILE" 2>/dev/null | grep 'Trip_Temp_C' | head -1 | awk '{print $2}')
  SVC=$(systemctl is-active throttled 2>/dev/null)
  ENERGY=$(powerprofilesctl get 2>/dev/null || echo "N/A")

  local GPU_W GPU_T GPU_CLK GPU_LIM GPU_MEM
  GPU_W=$(nvidia-smi   --query-gpu=power.draw      --format=csv,noheader,nounits 2>/dev/null | head -1 | xargs)
  GPU_T=$(nvidia-smi   --query-gpu=temperature.gpu --format=csv,noheader,nounits 2>/dev/null | head -1 | xargs)
  GPU_CLK=$(nvidia-smi --query-gpu=clocks.gr       --format=csv,noheader,nounits 2>/dev/null | head -1 | xargs)
  GPU_LIM=$(nvidia-smi --query-gpu=power.limit     --format=csv,noheader,nounits 2>/dev/null | head -1 | xargs)
  GPU_MEM=$(nvidia-smi --query-gpu=memory.used,memory.total --format=csv,noheader,nounits 2>/dev/null | head -1 | xargs)

  local SVC_COLOR="#1D9E75"
  [[ "$SVC" != "active" ]] && SVC_COLOR="#E24B4A"

  yad --info \
    --title="Status do Sistema — G15 Command Center" \
    --window-icon="$ICON" \
    --width=420 \
    --image="dialog-information" \
    --button="Fechar:0" \
    --text="\
<b><span color='#7eb8f7'>━━━━━━━━━━━━━━━━  CPU  ━━━━━━━━━━━━━━━━</span></b>
<b>Modelo:</b>      Intel Core i5-13450HX
<b>PL1 (base):</b>  ${PL1:-N/A} W
<b>PL2 (boost):</b> ${PL2:-N/A} W
<b>Temp máx:</b>   ${TEMP:-N/A} °C
<b>throttled:</b>  <span color='${SVC_COLOR}'><b>${SVC:-inativo}</b></span>
<b>Energia:</b>    <b>${ENERGY}</b>

<b><span color='#7eb8f7'>━━━━━━━━━━━━━━━━  GPU  ━━━━━━━━━━━━━━━━</span></b>
<b>Modelo:</b>      RTX 3050 6GB Laptop
<b>Power draw:</b>  ${GPU_W:-N/A} W   <b>Limite:</b> ${GPU_LIM:-N/A} W
<b>Temperatura:</b> ${GPU_T:-N/A} °C
<b>Clock:</b>       ${GPU_CLK:-N/A} MHz
<b>VRAM:</b>        ${GPU_MEM:-N/A} MiB"
}

# ===== MENU PRINCIPAL =====
main_menu() {
  local GPU_T CPU_SVC ENERGY
  GPU_T=$(nvidia-smi --query-gpu=temperature.gpu --format=csv,noheader,nounits 2>/dev/null | head -1 | xargs)
  CPU_SVC=$(systemctl is-active throttled 2>/dev/null)
  ENERGY=$(powerprofilesctl get 2>/dev/null || echo "N/A")
  local SVC_ICON="🟢"; [[ "$CPU_SVC" != "active" ]] && SVC_ICON="🔴"

  CHOICE=$(yad --list \
    --title="G15 Command Center" \
    --window-icon="$ICON" \
    --width=520 --height=420 \
    --text="<b>Dell G15 5530</b>  ·  i5-13450HX  ·  RTX 3050 6GB  ·  CachyOS\nthrottled: <b>${SVC_ICON} ${CPU_SVC:-inativo}</b>   GPU: <b>${GPU_T:-?}°C</b>   Energia: <b>${ENERGY}</b>\n" \
    --column="  Ação" \
    --column="Detalhes" \
    --column="Valores atuais" \
    --no-headers \
    --grid-lines=hor \
    --print-column=1 \
    --separator="" \
    "🎮  Modo Gamer"      "Performance máxima · energia: performance"  "PL1:${GAMER_PL1}W  PL2:${GAMER_PL2}W  ${GAMER_TEMP}°C" \
    "💼  Modo Trabalho"   "Silêncio e eficiência · energia: balanced"  "PL1:${WORK_PL1}W   PL2:${WORK_PL2}W  ${WORK_TEMP}°C"  \
    "🎛️  Personalizado"    "Valores manuais · energia: balanced"        "—"                                                      \
    "✏️  Editar Gamer"     "Ajustar e salvar perfil Gamer"              "PL1:${GAMER_PL1}W  PL2:${GAMER_PL2}W  ${GAMER_TEMP}°C" \
    "✏️  Editar Trabalho"  "Ajustar e salvar perfil Trabalho"           "PL1:${WORK_PL1}W   PL2:${WORK_PL2}W  ${WORK_TEMP}°C"  \
    "📊  Status"           "CPU + GPU + energia ao vivo"                "nvidia-smi + throttled + powerprofilesctl"              \
    "🔄  Restaurar"        "Voltar aos padrões otimizados"              "Gamer:60/80/95  Trabalho:45/60/85"                      \
    --button="Fechar:1" \
    2>/dev/null)

  echo "$CHOICE"
}

# ===== EDITAR PERFIL =====
edit_profile() {
  local PROFILE_NAME=$1
  local CUR_PL1 CUR_PL2 CUR_TEMP

  if [[ "$PROFILE_NAME" == "Gamer" ]]; then
    CUR_PL1=$GAMER_PL1; CUR_PL2=$GAMER_PL2; CUR_TEMP=$GAMER_TEMP
  else
    CUR_PL1=$WORK_PL1; CUR_PL2=$WORK_PL2; CUR_TEMP=$WORK_TEMP
  fi

  local OUT
  OUT=$(yad --form \
    --title="Editar Perfil: $PROFILE_NAME" \
    --window-icon="$ICON" \
    --width=420 \
    --text="<b>Perfil ${PROFILE_NAME}</b>  —  i5-13450HX\nAjuste os valores e clique em Salvar." \
    --separator="|" \
    --field="PL1 — TDP base (W):NUM"   "${CUR_PL1}!10..85!1" \
    --field="PL2 — Burst máx (W):NUM"  "${CUR_PL2}!10..100!1" \
    --field="Temperatura máx (°C):NUM" "${CUR_TEMP}!60..100!1" \
    --button="Salvar e Aplicar:0" \
    --button="Só Salvar:2" \
    --button="Cancelar:1" \
    2>/dev/null)

  local BTN=$?
  [[ $BTN -eq 1 ]] && return

  local NEW_PL1 NEW_PL2 NEW_TEMP
  NEW_PL1=$(echo "$OUT" | cut -d'|' -f1 | cut -d'.' -f1)
  NEW_PL2=$(echo "$OUT" | cut -d'|' -f2 | cut -d'.' -f1)
  NEW_TEMP=$(echo "$OUT" | cut -d'|' -f3 | cut -d'.' -f1)

  if [[ "$PROFILE_NAME" == "Gamer" ]]; then
    GAMER_PL1=$NEW_PL1; GAMER_PL2=$NEW_PL2; GAMER_TEMP=$NEW_TEMP
  else
    WORK_PL1=$NEW_PL1; WORK_PL2=$NEW_PL2; WORK_TEMP=$NEW_TEMP
  fi

  save_prefs

  if [[ $BTN -eq 0 ]]; then
    local ENERGY_MODE="balanced"
    [[ "$PROFILE_NAME" == "Gamer" ]] && ENERGY_MODE="performance"
    apply_profile "$NEW_PL1" "$NEW_PL2" "$NEW_TEMP" "$PROFILE_NAME" "$ENERGY_MODE"
  fi
}

# ===== MODO PERSONALIZADO =====
custom_mode() {
  local OUT
  OUT=$(yad --form \
    --title="Modo Personalizado" \
    --window-icon="$ICON" \
    --width=430 \
    --text="<b>Configuração manual</b>\ni5-13450HX: PL1 recomendado <b>55–65W</b>, PL2 até <b>95W</b>" \
    --separator="|" \
    --field="PL1 — TDP base (W):NUM"   "60!10..85!1" \
    --field="PL2 — Burst máx (W):NUM"  "80!10..100!1" \
    --field="Temperatura máx (°C):NUM" "95!60..100!1" \
    --button="Aplicar:0" \
    --button="Cancelar:1" \
    2>/dev/null) || return

  local PL1 PL2 TEMP
  PL1=$(echo "$OUT" | cut -d'|' -f1 | cut -d'.' -f1)
  PL2=$(echo "$OUT" | cut -d'|' -f2 | cut -d'.' -f1)
  TEMP=$(echo "$OUT" | cut -d'|' -f3 | cut -d'.' -f1)

  apply_profile "$PL1" "$PL2" "$TEMP" "Personalizado" "balanced"
}

# ===== RESTAURAR PADRÃO =====
restore_defaults() {
  yad --question \
    --title="Restaurar Padrão" \
    --window-icon="$ICON" \
    --width=400 \
    --image="dialog-warning" \
    --text="<b>Restaurar perfis otimizados para i5-13450HX?</b>\n\n\
<b>Gamer:</b>    PL1 ${DEFAULT_GAMER_PL1}W  |  PL2 ${DEFAULT_GAMER_PL2}W  |  ${DEFAULT_GAMER_TEMP}°C\n\
<b>Trabalho:</b> PL1 ${DEFAULT_WORK_PL1}W  |  PL2 ${DEFAULT_WORK_PL2}W  |  ${DEFAULT_WORK_TEMP}°C" \
    --button="Restaurar:0" \
    --button="Cancelar:1" 2>/dev/null || return

  GAMER_PL1=$DEFAULT_GAMER_PL1; GAMER_PL2=$DEFAULT_GAMER_PL2; GAMER_TEMP=$DEFAULT_GAMER_TEMP
  WORK_PL1=$DEFAULT_WORK_PL1;   WORK_PL2=$DEFAULT_WORK_PL2;   WORK_TEMP=$DEFAULT_WORK_TEMP
  save_prefs

  local PROFILE_CHOICE
  PROFILE_CHOICE=$(yad --list \
    --title="Aplicar perfil" \
    --window-icon="$ICON" \
    --width=320 --height=180 \
    --text="Qual perfil aplicar agora?" \
    --column="Perfil" --no-headers \
    --print-column=1 --separator="" \
    "🎮  Gamer" "💼  Trabalho" \
    --button="Aplicar:0" --button="Cancelar:1" 2>/dev/null) || return

  if [[ "$PROFILE_CHOICE" == *"Gamer"* ]]; then
    apply_profile "$GAMER_PL1" "$GAMER_PL2" "$GAMER_TEMP" "Gamer" "performance"
  else
    apply_profile "$WORK_PL1" "$WORK_PL2" "$WORK_TEMP" "Trabalho" "balanced"
  fi
}

# ===== MAIN =====
load_prefs

while true; do
  CHOICE=$(main_menu)
  [[ $? -ne 0 || -z "$CHOICE" ]] && break

  case "$CHOICE" in
    *"Modo Gamer"*)      apply_profile "$GAMER_PL1" "$GAMER_PL2" "$GAMER_TEMP" "Gamer"      "performance" ;;
    *"Modo Trabalho"*)   apply_profile "$WORK_PL1"  "$WORK_PL2"  "$WORK_TEMP"  "Trabalho"   "balanced"    ;;
    *"Personalizado"*)   custom_mode ;;
    *"Editar Gamer"*)    edit_profile "Gamer" ;;
    *"Editar Trabalho"*) edit_profile "Trabalho" ;;
    *"Status"*)          show_status ;;
    *"Restaurar"*)       restore_defaults ;;
  esac
done
