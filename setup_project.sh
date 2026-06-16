#!/bin/bash

#NB THE NOTES EXPLAIN THE LINE OF CODE DIRECTLY BELOW THEM

# This function runs only if the user presses Ctrl+C mid-setup.
# Instead of leaving a broken half-built project, it saves progress into a .tar.gz archive, then deletes the incomplete folder so nothing messy is left behind.
cleanup_on_interrupt() {
    echo ""
    echo "Interrupt detected! Cleaning up..."
    if [ -d "$PROJECT_DIR" ]; then
        tar -czf "${PROJECT_DIR}_archive.tar.gz" "$PROJECT_DIR"
        echo "Archived partial work to ${PROJECT_DIR}_archive.tar.gz"
        rm -rf "$PROJECT_DIR"
        echo "Removed incomplete directory."
    fi
    exit 1
}
trap cleanup_on_interrupt SIGINT
# Ask the user to name the project; this makes the script reusable for any class/cohort.
read -r -p "Enter a project name: " PROJECT_NAME
PROJECT_DIR="attendance_tracker_${PROJECT_NAME}"
echo "Building project: ${PROJECT_DIR}"
# Build the full directory structure in one step. -p creates parent folders as needed and won't error if they already exist.
if mkdir -p "${PROJECT_DIR}/Helpers" "${PROJECT_DIR}/reports"; then
   echo "Created folder structure for ${PROJECT_DIR}"
else
   echo "Error: Could not create directories. Check your permissions."
   exit 1
fi

# Generate the settings file and the attendance treshhold which can be changed by the user later on via sed.
cat << 'EOF' > "${PROJECT_DIR}/Helpers/config.json"
{
    "thresholds": {
        "warning": 75,
        "failure": 50
    },
    "run_mode": "live",
    "total_sessions": 15
}
EOF
# Generate the sample student data the Python program will read.
cat << 'EOF' > "${PROJECT_DIR}/Helpers/assets.csv"
Email,Names,Attendance Count,Absence Count
alice@example.com,Alice Johnson,14,1
bob@example.com,Bob Smith,7,8
charlie@example.com,Charlie Davis,4,11
diana@example.com,Diana Prince,15,0
EOF
# Generate the main program. Quoted 'EOF' is essential here so bash leaves the
# Python f-strings and braces ({datetime.now()}, config['thresholds']) untouched.
cat << 'EOF' > "${PROJECT_DIR}/attendance_checker.py"
import csv
import json
import os
from datetime import datetime

def run_attendance_check():
    with open('Helpers/config.json', 'r') as f:
        config = json.load(f)
    if os.path.exists('reports/reports.log'):
        timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        os.rename('reports/reports.log', f'reports/reports_{timestamp}.log.archive')

    with open('Helpers/assets.csv', mode='r') as f, open('reports/reports.log', 'w') as log:
        reader = csv.DictReader(f)
        total_sessions = config['total_sessions']
        log.write(f"--- Attendance Report Run: {datetime.now()} ---\n")
        for row in reader:
            name = row['Names']
            email = row['Email']
            attended = int(row['Attendance Count'])
            attendance_pct = (attended / total_sessions) * 100
            message = ""
            if attendance_pct < config['thresholds']['failure']:
                message = f"URGENT: {name}, your attendance is {attendance_pct:.1f}%. You will fail this class."
            elif attendance_pct < config['thresholds']['warning']:
                message = f"WARNING: {name}, your attendance is {attendance_pct:.1f}%. Please be careful."
            if message:
                if config['run_mode'] == "live":
                    log.write(f"[{datetime.now()}] ALERT SENT TO {email}: {message}\n")
                    print(f"Logged alert for {name}")
                else:
                    print(f"[DRY RUN] Email to {email}: {message}")

if __name__ == "__main__":
    run_attendance_check()
EOF
# Create a placeholder report file; the Python overwrites it with real results when run.
cat << 'EOF' > "${PROJECT_DIR}/reports/reports.log"
--- Attendance Report Placeholder ---
EOF
# Optionally let the user customise the thresholds if they want.

read -r -p "Update thresholds? (y/n): " UPDATE_CHOICE
if [ "$UPDATE_CHOICE" = "y" ]; then
    read -r -p "New warning threshold: " NEW_WARNING
    read -r -p "New failure threshold: " NEW_FAILURE

      if [[ "$NEW_WARNING" =~ ^[0-9]+$ ]] && [[ "$NEW_FAILURE" =~ ^[0-9]+$ ]]; then
        sed -i "s/\"warning\": 75/\"warning\": $NEW_WARNING/" "${PROJECT_DIR}/Helpers/config.json"
        sed -i "s/\"failure\": 50/\"failure\": $NEW_FAILURE/" "${PROJECT_DIR}/Helpers/config.json"
        echo "Thresholds updated."
    else
        echo "Invalid input: thresholds must be all numbers. Default values will be kept"
    fi
else
    echo "Keeping default thresholds."
fi
# Verify python3 exists before finishing, so the generated app can actually run.
# Output is sent to /dev/null because we only care whether the check passes, not the version text.
if python3 --version > /dev/null 2>&1; then
    echo "Health check passed: python3 is installed."
else
    echo "Warning: python3 is not installed."
fi
# Confirm to the user that setup completed successfully.
echo "All files created."

