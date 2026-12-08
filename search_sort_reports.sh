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
    echo "sort_tasks not done yet"
}

daily_report() {
    echo "daily_report not done yet"
}

weekly_report() {
    echo "weekly_report not done yet"
}

# temporary test line, remove later
search_tasks
