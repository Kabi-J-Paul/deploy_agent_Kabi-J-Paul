# Student Attendance Tracker — Setup Script

`setup_project.sh` automatically builds a Student Attendance Tracker project:
it creates the folder structure, generates the files, lets you set thresholds,
checks for python3, and cleans up safely if interrupted.

## How to run it

First set execute permission on the script `chmod +x setup_project.sh`.

Next, you then run the program by entering `./setup_project.sh` into your terminal.

Enter your project name when prompted, then choose whether to update the
attendance thresholds (these are written into `config.json`).
Note that the threshold values must all be strictly numbers.
If you refuse to update the attendance thresholds or you enter wrong 
input, the default values will be used.

## How to use the Archive feature

The script traps Ctrl+C (SIGINT). If you press `Ctrl+C` mid-run, it bundles
the current work into `attendance_tracker_<name>_archive.tar.gz` and deletes
the incomplete folder, so no half-built mess is left behind.
