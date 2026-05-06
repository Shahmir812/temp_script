#!/usr/bin/env bash
set -euo pipefail

# OEL Operating System lab runner.
# Run from a fresh folder, or from a folder containing UniversityData.

timestamp="$(date +%Y%m%d_%H%M%S)"
start_dir="$(pwd)"
evidence_dir="$start_dir/OEL_Evidence_$timestamp"
transcript="$evidence_dir/terminal_transcript.txt"
commands_log="$evidence_dir/commands_executed_in_order.txt"
screenshots_dir="$evidence_dir/screenshots_after_each_command"
screenshot_counter=0
png_support_checked=0
png_support_available=0

mkdir -p "$evidence_dir" "$screenshots_dir"
: > "$transcript"
: > "$commands_log"

print_section() {
  local title="$1"
  printf '\n\n========== %s ==========\n' "$title" | tee -a "$transcript"
}

run_cmd() {
  local cmd="$1"
  local exit_code=0
  printf '%s\n' "$cmd" >> "$commands_log"
  printf '\n$ %s\n' "$cmd" | tee -a "$transcript"
  if [[ "$cmd" == cd\ * ]]; then
    set +e
    eval "$cmd"
    exit_code=$?
    set -e
  else
    set +e
    eval "$cmd" 2>&1 | tee -a "$transcript"
    exit_code=${PIPESTATUS[0]}
    set -e
  fi

  screenshot_after_command "$cmd"

  if [ "$exit_code" -ne 0 ]; then
    exit "$exit_code"
  fi
}

write_sample_data() {
  mkdir -p UniversityData

  cat > UniversityData/BSDS_students.txt <<'DATA'
Ali Khan,BSDS,Semester 1,Roll 001
Sara Ahmed,BSDS,Semester 2,Roll 002
Usman Malik,BSDS,Semester 3,Roll 003
Ayesha Noor,BSDS,Semester 4,Roll 004
Bilal Raza,BSDS,Semester 5,Roll 005
Hina Shah,BSDS,Semester 6,Roll 006
Zain Iqbal,BSDS,Semester 7,Roll 007
Mariam Saleem,BSDS,Semester 8,Roll 008
DATA

  cat > UniversityData/BSIT_students.txt <<'DATA'
Hamza Tariq,BSIT,Semester 1,Roll 101
Laiba Asif,BSIT,Semester 2,Roll 102
Kashif Javed,BSIT,Semester 3,Roll 103
Iqra Zafar,BSIT,Semester 4,Roll 104
Noman Saeed,BSIT,Semester 5,Roll 105
Sadia Imran,BSIT,Semester 6,Roll 106
Farhan Qureshi,BSIT,Semester 7,Roll 107
Mehwish Arif,BSIT,Semester 8,Roll 108
DATA

  cat > UniversityData/BSE_students.txt <<'DATA'
Danish Ali,BSE,Semester 1,Roll 201
Rabia Fatima,BSE,Semester 2,Roll 202
Omer Siddiq,BSE,Semester 3,Roll 203
Noor Hassan,BSE,Semester 4,Roll 204
Talha Butt,BSE,Semester 5,Roll 205
Maha Nadeem,BSE,Semester 6,Roll 206
Ahmed Waqas,BSE,Semester 7,Roll 207
Sana Yousaf,BSE,Semester 8,Roll 208
DATA

  cat UniversityData/BSDS_students.txt UniversityData/BSIT_students.txt UniversityData/BSE_students.txt > UniversityData/students.txt

  cat > UniversityData/fee_defaulters.txt <<'DATA'
Sara Ahmed
Bilal Raza
Laiba Asif
Noman Saeed
Rabia Fatima
Talha Butt
DATA
}

prepare_university_data() {
  if [ ! -d "UniversityData" ]; then
    print_section "Sample Data Setup"
    printf '%s\n' "UniversityData was not found, so sample data is being created." | tee -a "$transcript"
    write_sample_data
    return
  fi

  if ! compgen -G "UniversityData/BSDS_*" >/dev/null || \
     ! compgen -G "UniversityData/BSIT_*" >/dev/null || \
     ! compgen -G "UniversityData/BSE_*" >/dev/null || \
     [ ! -f "UniversityData/students.txt" ] || \
     [ ! -f "UniversityData/fee_defaulters.txt" ]; then
    print_section "Sample Data Repair"
    printf '%s\n' "UniversityData exists, but required starter files are missing, so sample files are being added." | tee -a "$transcript"
    write_sample_data
  fi
}

screenshot_name_from_command() {
  local cmd="$1"
  printf '%s' "$cmd" | tr ' /' '__' | tr -cd 'A-Za-z0-9_.-' | cut -c1-60
}

ensure_png_support() {
  if [ "$png_support_checked" -eq 1 ]; then
    return
  fi

  png_support_checked=1
  if ! python3 -c "import PIL" >/dev/null 2>&1; then
    printf '\nPillow is missing. Trying to install it with pip for PNG generation...\n' | tee -a "$transcript"
    python3 -m pip install --user pillow >/tmp/oel_pillow_install.log 2>&1 || true
  fi

  if ! python3 -c "import PIL" >/dev/null 2>&1; then
    {
      printf '\nPNG screenshot preview was not created because Pillow is not installed.\n'
      printf 'On Amazon Linux, run one of these, then run this script again:\n'
      printf '  sudo dnf install -y python3-pillow\n'
      printf '  sudo yum install -y python3-pillow\n'
      printf '  python3 -m pip install --user pillow\n'
    } | tee -a "$transcript"
    png_support_available=0
    return
  fi

  png_support_available=1
}

create_terminal_image() {
  local source_file="$1"
  local image_file="$2"

  ensure_png_support
  if [ "$png_support_available" -ne 1 ]; then
    return 0
  fi

  python3 - "$source_file" "$image_file" <<'PY' 2>/tmp/oel_png_error.log || true
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

source = Path(sys.argv[1])
target = Path(sys.argv[2])
lines = source.read_text(errors="replace").splitlines()[:55]
width = 1200
top_bar = 38
padding = 28
line_height = 22
height = max(260, top_bar + padding + line_height * (len(lines) + 1))

def trim(line, limit=118):
    return line if len(line) <= limit else line[: limit - 3] + "..."

image = Image.new("RGB", (width, height), "#101418")
draw = ImageDraw.Draw(image)
draw.rectangle((0, 0, width, top_bar), fill="#20262d")
draw.ellipse((18, 13, 30, 25), fill="#ff5f57")
draw.ellipse((38, 13, 50, 25), fill="#ffbd2e")
draw.ellipse((58, 13, 70, 25), fill="#28c840")

font = None
for font_path in (
    "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf",
    "/usr/share/fonts/dejavu/DejaVuSansMono.ttf",
    "/Library/Fonts/Menlo.ttc",
):
    if Path(font_path).exists():
        font = ImageFont.truetype(font_path, 16)
        break
if font is None:
    font = ImageFont.load_default()

y = top_bar + padding
for line in lines:
    draw.text((padding, y), trim(line), fill="#d7dde5", font=font)
    y += line_height

image.save(target)
PY
}

screenshot_after_command() {
  local cmd="$1"
  local safe_name
  screenshot_counter=$((screenshot_counter + 1))
  safe_name="$(screenshot_name_from_command "$cmd")"
  create_terminal_image "$transcript" "$screenshots_dir/$(printf '%03d' "$screenshot_counter")_${safe_name}.png"
}

print_section "Task 1: Basic Navigation and Exploration"
run_cmd "pwd"
run_cmd "ls -la"
prepare_university_data
run_cmd "cd UniversityData"
run_cmd "whoami"

print_section "Task 2: Directory Organization"
run_cmd "mkdir -p OrganizedData/BSDS OrganizedData/BSIT OrganizedData/BSE"
run_cmd "mv BSDS_* OrganizedData/BSDS/"
run_cmd "mv BSIT_* OrganizedData/BSIT/"
run_cmd "mv BSE_* OrganizedData/BSE/"

print_section "Task 3: File Creation and Editing"
for program in BSDS BSIT BSE; do
  run_cmd "cd '$start_dir/UniversityData/OrganizedData/$program'"
  run_cmd "touch BatchFall26.txt BatchSpring26.txt BatchFall25.txt BatchSpring25.txt BatchFall24.txt BatchSpring24.txt BatchFall23.txt BatchSpring23.txt"
  run_cmd "for f in Batch*.txt; do echo '$program' >> \"\$f\"; done"
done

print_section "Task 4: Semester Files"
for program in BSDS BSIT BSE; do
  run_cmd "cd '$start_dir/UniversityData/OrganizedData/$program'"
  run_cmd "for i in {1..8}; do touch \"Semester\$i.txt\"; done"
  run_cmd "for i in {1..8}; do grep \"Semester \$i\" ${program}_students.txt > \"Semester\$i.txt\"; done"
done

print_section "Task 5: Fee Defaulter Identification"
run_cmd "cd '$start_dir/UniversityData'"
run_cmd "grep -Ff fee_defaulters.txt students.txt > matched_defaulters.txt"
run_cmd "rm -f DefaultReportFile.txt; while read name; do grep \"\$name\" students.txt >> DefaultReportFile.txt; done < fee_defaulters.txt"

print_section "Task 6: File Processing Utilities"
run_cmd "head -5 students.txt"
run_cmd "tail -5 students.txt"
run_cmd "sort students.txt"
run_cmd "sort students.txt -o students_sorted.txt"
run_cmd "split -l 50 students.txt part_"

print_section "Task 7: Permissions and Security"
run_cmd "chmod 600 OrganizedData/BSDS/*.txt"
run_cmd "chmod 600 OrganizedData/BSIT/*.txt"
run_cmd "chmod 600 OrganizedData/BSE/*.txt"
run_cmd "ls -l OrganizedData/BSDS/"

print_section "Submission Log"
run_cmd "cp '$commands_log' commands_log.txt"
cp "$commands_log" "$start_dir/UniversityData/commands_executed_in_order.txt"
cp "$transcript" "$start_dir/UniversityData/terminal_transcript.txt"
create_terminal_image "$transcript" "$evidence_dir/terminal_screenshot_preview.png"

printf '\nDone.\nEvidence folder: %s\nTranscript: %s\nCommands log: %s\n' "$evidence_dir" "$transcript" "$commands_log" | tee -a "$transcript"
