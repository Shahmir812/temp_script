# OEL Semester IV Operating System Linux Lab Runner

This folder contains a Bash script that runs the Linux commands for the OEL tasks and saves evidence files.

## Files

- `run_oel_lab.sh` - main Bash script
- `README.md` - instructions

## How to Run on Linux

```bash
cd /path/to/this/folder
chmod +x run_oel_lab.sh
./run_oel_lab.sh
```

Run it from the folder where `UniversityData` exists. If `UniversityData` is missing, the script creates sample data so the full command sequence can still be tested.

## What the Script Produces

The script creates:

- `UniversityData/OrganizedData/BSDS`
- `UniversityData/OrganizedData/BSIT`
- `UniversityData/OrganizedData/BSE`
- batch files for Fall/Spring batches
- semester files from Semester 1 to Semester 8
- `matched_defaulters.txt`
- `DefaultReportFile.txt`
- `students_sorted.txt`
- split files named `part_*`
- `commands_log.txt`
- `commands_executed_in_order.txt`
- `terminal_transcript.txt`
- an `OEL_Evidence_*` folder containing the transcript and command order

## Evidence Files

After running, check:

- `OEL_Evidence_*/commands_executed_in_order.txt`
- `OEL_Evidence_*/terminal_transcript.txt`
- `OEL_Evidence_*/terminal_screenshot_preview.png`

The transcript shows each command with a `$` prompt followed by its output.
