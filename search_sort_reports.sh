#!/bin/bash

TASK_FILE="test_tasks.txt"

search_tasks() {
   read -p "Enter a keyword to search for: " keyword

    if [ -z "$keyword" ]; then
        echo "Error: keyword cannot be empty."
        return
    fi

    results=$(grep -i "$keyword" "$TASK_FILE")

    if [ -z "$results" ]; then
        echo "No tasks found matching '$keyword'."
    else
        echo "Search results for '$keyword':"
        echo "$results"
    fi
}

sort_tasks() {
   echo "Sort tasks by:"
    echo "1. Priority (High to Low)"
    echo "2. Due date (earliest first)"
    read -p "Enter choice: " choice

    case "$choice" in
        1)
            awk -F'|' '{ if ($4=="High") n=1; else if ($4=="Medium") n=2; else n=3; print n "|" $0 }' "$TASK_FILE" | sort -t'|' -k1,1n | cut -d'|' -f2-
            ;;
        2)
            sort -t'|' -k5,5 "$TASK_FILE"
            ;;
        *)
            echo "Error: invalid choice."
            ;;
    esac
}

daily_report() {
   today=$(date +%F)

    echo "===== DAILY TASK REPORT: $today =====" > daily_report.txt
    echo "" >> daily_report.txt

    echo "Completed tasks due today:" >> daily_report.txt
    awk -F'|' -v t="$today" '$5==t && $6=="Done"' "$TASK_FILE" >> daily_report.txt
    echo "" >> daily_report.txt

    echo "Pending tasks due today:" >> daily_report.txt
    awk -F'|' -v t="$today" '$5==t && $6=="Pending"' "$TASK_FILE" >> daily_report.txt
    echo "" >> daily_report.txt

    echo "Overdue tasks:" >> daily_report.txt
    awk -F'|' -v t="$today" '$5<t && $6=="Pending"' "$TASK_FILE" >> daily_report.txt

    cat daily_report.txt
}

weekly_report() {
    today=$(date +%F)
    week_end=$(date -d "+7 days" +%F)

    echo "===== WEEKLY TASK REPORT: $today to $week_end =====" > weekly_report.txt
    echo "" >> weekly_report.txt

    echo "Completed tasks due this week:" >> weekly_report.txt
    awk -F'|' -v s="$today" -v e="$week_end" '$5>=s && $5<=e && $6=="Done"' "$TASK_FILE" >> weekly_report.txt
    echo "" >> weekly_report.txt

    echo "Pending tasks due this week:" >> weekly_report.txt
    awk -F'|' -v s="$today" -v e="$week_end" '$5>=s && $5<=e && $6=="Pending"' "$TASK_FILE" >> weekly_report.txt
    echo "" >> weekly_report.txt

    echo "Overdue tasks:" >> weekly_report.txt
    awk -F'|' -v t="$today" '$5<t && $6=="Pending"' "$TASK_FILE" >> weekly_report.txt

    cat weekly_report.txt
}

# temporary test line, remove later
daily_report
weekly_report
