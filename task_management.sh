
#!/bin/bash

TASK_FILE="test_tasks.txt"

add_task() {

    echo "===== ADD NEW TASK ====="

    read -p "Enter task name: " task_name
    read -p "Enter description: " description
    read -p "Enter priority (High/Medium/Low): " priority
    read -p "Enter due date (YYYY-MM-DD): " due_date

    if [ -z "$task_name" ] || [ -z "$description" ]; then
        echo "Error: Task name and description cannot be empty."
        return
    fi

    case "$priority" in
        High|Medium|Low)
            ;;
        *)
            echo "Error: Invalid priority."
            return
            ;;
    esac

    if [[ ! "$due_date" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
        echo "Error: Invalid date format."
        return
    fi

    task_id=$(awk -F'|' 'BEGIN {max=0} $1+0>max {max=$1} END {print max+1}' "$TASK_FILE")

    echo "$task_id|$task_name|$description|$priority|$due_date|Pending" >> "$TASK_FILE"

    echo "Task added successfully!"
}


view_tasks() {

    echo "===== ALL TASKS ====="

    if [ ! -s "$TASK_FILE" ]; then
        echo "No tasks available."
        return
    fi

    printf "%-5s %-20s %-30s %-10s %-12s %-10s\n" \
    "ID" "Task" "Description" "Priority" "Due Date" "Status"

    echo "--------------------------------------------------------------------------------"

    while IFS='|' read -r id name description priority due_date status
    do
        printf "%-5s %-20s %-30s %-10s %-12s %-10s\n" \
        "$id" "$name" "$description" "$priority" "$due_date" "$status"
    done < "$TASK_FILE"
}


edit_task() {

    echo "===== EDIT TASK ====="

    read -p "Enter the ID of the task to edit: " search_id

    if [ -z "$search_id" ]; then
        echo "Error: Task ID cannot be empty."
        return
    fi

    if ! grep -q "^${search_id}|" "$TASK_FILE"; then
        echo "Error: Task not found."
        return
    fi

    read -p "Enter new task name: " new_name
    read -p "Enter new description: " new_description
    read -p "Enter new priority (High/Medium/Low): " new_priority
    read -p "Enter new due date (YYYY-MM-DD): " new_due_date

    if [ -z "$new_name" ] || [ -z "$new_description" ]; then
        echo "Error: Name and description cannot be empty."
        return
    fi

    case "$new_priority" in
        High|Medium|Low)
            ;;
        *)
            echo "Error: Invalid priority."
            return
            ;;
    esac

    if [[ ! "$new_due_date" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
        echo "Error: Invalid date format."
        return
    fi

    temp_file="${TASK_FILE}.tmp"

    while IFS= read -r line || [[ -n "$line" ]]
    do
        IFS='|' read -r id name description priority due_date status <<< "$line"

        if [ "$id" = "$search_id" ]; then
            echo "$id|$new_name|$new_description|$new_priority|$new_due_date|$status" >> "$temp_file"
        else
            echo "$line" >> "$temp_file"
        fi

    done < "$TASK_FILE"

    mv "$temp_file" "$TASK_FILE"

    echo "Task updated successfully!"
}

delete_task() {

    echo "===== DELETE TASK ====="

    read -p "Enter the ID of the task to delete: " delete_id

    if [ -z "$delete_id" ]; then
        echo "Error: Task ID cannot be empty."
        return
    fi

    if ! grep -q "^${delete_id}|" "$TASK_FILE"; then
        echo "Error: Task not found."
        return
    fi

    temp_file="${TASK_FILE}.tmp"

    : > "$temp_file"

    while IFS= read -r line || [[ -n "$line" ]]
    do
        IFS='|' read -r id name description priority due_date status <<< "$line"

        if [ "$id" != "$delete_id" ]; then
            echo "$line" >> "$temp_file"
        fi

    done < "$TASK_FILE"

    mv "$temp_file" "$TASK_FILE"

    echo "Task deleted successfully!"
}

complete_task() {

    echo "===== COMPLETE TASK ====="

    read -p "Enter the ID of the task to complete: " complete_id

    if [ -z "$complete_id" ]; then
        echo "Error: Task ID cannot be empty."
        return
    fi

    if ! grep -q "^${complete_id}|" "$TASK_FILE"; then
        echo "Error: Task not found."
        return
    fi

    temp_file="${TASK_FILE}.tmp"

    while IFS='|' read -r id name description priority due_date status
    do
        if [ "$id" = "$complete_id" ]; then
            status="Done"
        fi

        echo "$id|$name|$description|$priority|$due_date|$status" >> "$temp_file"

    done < "$TASK_FILE"

    mv "$temp_file" "$TASK_FILE"

    echo "Task marked as completed!"
}




