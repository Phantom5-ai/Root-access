#!/bin/bash


DATA_FILE="${TODO_FILE:-$HOME/.todo_tasks.txt}"
REPORT_DIR="${TODO_REPORTS:-$HOME/todo_reports}"

touch "$DATA_FILE"
mkdir -p "$REPORT_DIR"



clean() {
    echo "$1" | tr -d '|' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//'
}

pause() {
    read -rp "Press Enter to continue..." _
}


valid_date() {
    [[ "$1" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] || return 1
    [[ "$(date -d "$1" +%F 2>/dev/null)" == "$1" ]]
}

normalize_priority() {
    case "$(echo "$1" | tr '[:upper:]' '[:lower:]')" in
        h|high|1)   echo "High" ;;
        m|medium|2) echo "Medium" ;;
        l|low|3)    echo "Low" ;;
        *)          echo "" ;;
    esac
}

next_id() {
    awk -F'|' 'BEGIN{m=0} $1+0>m{m=$1+0} END{print m+1}' "$DATA_FILE"
}

task_exists() {
    [[ "$1" =~ ^[0-9]+$ ]] && awk -F'|' -v id="$1" '$1==id{f=1} END{exit !f}' "$DATA_FILE"
}

print_tasks() {
    awk -F'|' '
    BEGIN {
        printf "%-4s %-22s %-28s %-8s %-11s %-10s\n", "ID","NAME","DESCRIPTION","PRIORITY","DUE","STATUS"
        print "---------------------------------------------------------------------------------------"
    }
    {
        n=$2;  if (length(n)>20) n=substr(n,1,19)  "…"
        d=$3;  if (length(d)>26) d=substr(d,1,25)  "…"
        printf "%-4s %-22s %-28s %-8s %-11s %-10s\n", $1,n,d,$4,$5,$6
        count++
    }
    END { if (!count) print "(no tasks to show)" }'
}

add_task() {
    echo "=== Add a New Task ==="
    local name desc pr due

    while true; do
        read -rp "Task name: " name; name=$(clean "$name")
        [[ -n "$name" ]] && break
        echo "Error: task name cannot be empty."
    done

    read -rp "Description: " desc; desc=$(clean "$desc")
    [[ -z "$desc" ]] && desc="-"

    while true; do
        read -rp "Priority (High/Medium/Low): " pr; pr=$(normalize_priority "$pr")
        [[ -n "$pr" ]] && break
        echo "Error: enter High, Medium or Low (or H/M/L)."
    done

    while true; do
        read -rp "Due date (YYYY-MM-DD): " due
        valid_date "$due" && break
        echo "Error: invalid date. Use the format YYYY-MM-DD."
    done

    local id; id=$(next_id)
    echo "$id|$name|$desc|$pr|$due|Pending|-" >> "$DATA_FILE"
    echo "Task #$id \"$name\" added successfully."
}

view_tasks() {
    echo "=== All Tasks ==="
    print_tasks < "$DATA_FILE"
}

edit_task() {
    echo "=== Edit a Task ==="
    view_tasks
    local id; read -rp "Enter Task ID to edit: " id
    if ! task_exists "$id"; then echo "Error: no task with ID '$id'."; return; fi

    local line; line=$(awk -F'|' -v id="$id" '$1==id' "$DATA_FILE")
    IFS='|' read -r _ cname cdesc cpr cdue cstatus ccomp <<< "$line"
    echo "(Press Enter to keep the current value)"

    local name desc pr due
    read -rp "Name [$cname]: " name; name=$(clean "$name"); [[ -z "$name" ]] && name="$cname"
    read -rp "Description [$cdesc]: " desc; desc=$(clean "$desc"); [[ -z "$desc" ]] && desc="$cdesc"

    while true; do
        read -rp "Priority [$cpr]: " pr
        if [[ -z "$pr" ]]; then pr="$cpr"; break; fi
        pr=$(normalize_priority "$pr"); [[ -n "$pr" ]] && break
        echo "Error: enter High, Medium or Low."
    done

    while true; do
        read -rp "Due date [$cdue]: " due
        if [[ -z "$due" ]]; then due="$cdue"; break; fi
        valid_date "$due" && break
        echo "Error: invalid date. Use YYYY-MM-DD."
    done

    local tmp; tmp=$(mktemp)
    awk -F'|' -v OFS='|' -v id="$id" -v n="$name" -v d="$desc" -v p="$pr" -v due="$due" \
        '$1==id{$2=n;$3=d;$4=p;$5=due} {print}' "$DATA_FILE" > "$tmp" && mv "$tmp" "$DATA_FILE"
    echo "Task #$id updated successfully."
}

delete_task() {
    echo "=== Delete a Task ==="
    view_tasks
    local id; read -rp "Enter Task ID to delete: " id
    if ! task_exists "$id"; then echo "Error: no task with ID '$id'."; return; fi

    local confirm; read -rp "Delete task #$id? (y/n): " confirm
    if [[ "$confirm" =~ ^[Yy]$ ]]; then
        local tmp; tmp=$(mktemp)
        awk -F'|' -v id="$id" '$1!=id' "$DATA_FILE" > "$tmp" && mv "$tmp" "$DATA_FILE"
        echo "Task #$id deleted."
    else
        echo "Deletion cancelled."
    fi
}

complete_task() {
    echo "=== Mark a Task as Completed ==="
    awk -F'|' '$6=="Pending"' "$DATA_FILE" | print_tasks
    local id; read -rp "Enter Task ID to mark completed: " id
    if ! task_exists "$id"; then echo "Error: no task with ID '$id'."; return; fi

    local status; status=$(awk -F'|' -v id="$id" '$1==id{print $6}' "$DATA_FILE")
    if [[ "$status" == "Completed" ]]; then echo "Task #$id is already completed."; return; fi

    local tmp today; tmp=$(mktemp); today=$(date +%F)
    awk -F'|' -v OFS='|' -v id="$id" -v t="$today" \
        '$1==id{$6="Completed";$7=t} {print}' "$DATA_FILE" > "$tmp" && mv "$tmp" "$DATA_FILE"
    echo "Task #$id marked as completed."
}

search_tasks() {
    echo "=== Search Tasks ==="
    local kw; read -rp "Search keyword: " kw; kw=$(clean "$kw")
    if [[ -z "$kw" ]]; then echo "Error: keyword cannot be empty."; return; fi

    echo "Results for \"$kw\":"
    grep -i -F -- "$kw" "$DATA_FILE" | print_tasks
}

sort_tasks() {
    echo "=== Sort Tasks ==="
    echo "1. By priority (High -> Low)"
    echo "2. By due date (earliest first)"
    local c; read -rp "Choice: " c
    case "$c" in
        1)
            awk -F'|' -v OFS='|' '{r=($4=="High")?1:($4=="Medium")?2:3; print r,$0}' "$DATA_FILE" \
                | sort -t'|' -k1,1n -k6,6 | cut -d'|' -f2- | print_tasks ;;
        2)
            sort -t'|' -k5,5 "$DATA_FILE" | print_tasks ;;
        *)
            echo "Error: invalid choice." ;;
    esac
}

generate_report() {
    local label="$1" days="$2"
    local today start end file
    today=$(date +%F)
    start=$(date -d "$today - $((days - 1)) days" +%F)
    end=$(date -d "$today + $((days - 1)) days" +%F)
    file="$REPORT_DIR/${label,,}_report_$today.txt"

    {
        echo "=============================================="
        echo "  $label TASK REPORT  -  generated $(date '+%F %H:%M')"
        if [[ "$days" -eq 1 ]]; then
            echo "  Period: $today"
        else
            echo "  Period: $start to $today (completed) / $today to $end (upcoming)"
        fi
        echo "=============================================="

        echo
        echo "--- Completed in this period ---"
        awk -F'|' -v s="$start" -v e="$today" '$6=="Completed" && $7>=s && $7<=e' "$DATA_FILE" | print_tasks

        echo
        echo "--- Pending, due in this period ---"
        awk -F'|' -v s="$today" -v e="$end" '$6=="Pending" && $5>=s && $5<=e' "$DATA_FILE" | print_tasks

        echo
        echo "--- Overdue (pending, past due date) ---"
        awk -F'|' -v t="$today" '$6=="Pending" && $5<t' "$DATA_FILE" | print_tasks

        echo
        echo "--- Summary (all tasks) ---"
        awk -F'|' '
            {total++}
            $6=="Completed"{done++}
            $6=="Pending"{pend++}
            END{printf "Total: %d | Completed: %d | Pending: %d\n", total, done, pend}' "$DATA_FILE"
    } | tee "$file"

    echo
    echo "Report saved to: $file"
}

show_menu() {
    echo
    echo "=========================================="
    echo "     PERSONAL TO-DO LIST MANAGER"
    echo "=========================================="
    echo " 1. Add a New Task"
    echo " 2. View All Tasks"
    echo " 3. Edit an Existing Task"
    echo " 4. Delete a Task"
    echo " 5. Mark a Task as Completed"
    echo " 6. Search for a Task"
    echo " 7. Sort Tasks by Priority"
    echo " 8. Generate Daily Task Report"
    echo " 9. Generate Weekly Task Report"
    echo "10. Exit"
    echo "=========================================="
}

main() {
    while true; do
        show_menu
        read -rp "Enter your choice (1-10): " choice
        echo
        case "$choice" in
            1)  add_task ;;
            2)  view_tasks ;;
            3)  edit_task ;;
            4)  delete_task ;;
            5)  complete_task ;;
            6)  search_tasks ;;
            7)  sort_tasks ;;
            8)  generate_report "Daily" 1 ;;
            9)  generate_report "Weekly" 7 ;;
            10) echo "Goodbye! Stay productive."; exit 0 ;;
            *)  echo "Error: invalid option '$choice'. Please choose 1-10." ;;
        esac
        pause
    done
}

main