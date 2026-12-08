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
    echo "daily_report not done yet"
}

weekly_report() {
    echo "weekly_report not done yet"
}

# temporary test line, remove later
sort_tasks
