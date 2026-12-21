
#!/bin/bash

# ==================================================
# HOSTEL MANAGEMENT SYSTEM (HMS)
# Operating Systems Semester Project
# ==================================================

# Project paths
BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA_DIR="$BASE_DIR/data"

USER_FILE="$DATA_DIR/users.txt"
STUDENT_FILE="$DATA_DIR/students.txt"
ROOM_FILE="$DATA_DIR/rooms.txt"
FEE_FILE="$DATA_DIR/fees.txt"

LOG_DIR="$BASE_DIR/logs"
LOG_FILE="$LOG_DIR/activity.log"

mkdir -p "$LOG_DIR"
touch "$LOG_FILE"

mkdir -p "$DATA_DIR"
touch "$STUDENT_FILE" "$ROOM_FILE" "$FEE_FILE"

# Terminal colors
GREEN='\033[0;32m'
RED='\033[0;31m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
NC='\033[0m'


# ==================================================
# AUTOMATIC ACTIVITY LOGGING
# ==================================================

log_activity()
{
    local action="$1"
    local current_time

    current_time=$(date '+%d-%m-%Y %I:%M:%S %p')

    echo "[$current_time] $action" >> "$LOG_FILE"
}


# ==================================================
# ADMIN ACCOUNT INITIALIZATION
# ==================================================

initialize_admin()
{
    if [[ ! -s "$USER_FILE" ]]; then
        password_hash=$(printf '%s' 'admin123' | sha256sum | awk '{print $1}')
        printf 'admin:%s\n' "$password_hash" > "$USER_FILE"
        chmod 600 "$USER_FILE"
    fi
}


# ==================================================
# ADMIN LOGIN
# ==================================================

admin_login()
{
    clear

    echo -e "${CYAN}"
    echo "======================================"
    echo "              ADMIN LOGIN"
    echo "======================================"
    echo -e "${NC}"

    local authenticated=false

    for ((attempt=1; attempt<=3; attempt++))
    do
        echo
        read -rp "Enter Username: " username
        read -rsp "Enter Password: " password
        echo

        input_hash=$(printf '%s' "$password" | sha256sum | awk '{print $1}')

        while IFS=: read -r stored_username stored_hash
        do
            if [[ "$username" == "$stored_username" &&
                  "$input_hash" == "$stored_hash" ]]; then
                authenticated=true
                break
            fi
        done < "$USER_FILE"

        if [[ "$authenticated" == true ]]; then
            echo
            echo -e "${GREEN}Login Successful! Welcome, $username.${NC}"
            log_activity "Admin Login: $username"
            sleep 1
            admin_dashboard
            return
        else
            remaining=$((3-attempt))
            echo -e "${RED}Invalid username or password!${NC}"
            echo "Attempts remaining: $remaining"
        fi
    done

    echo
    echo -e "${RED}Access Denied!${NC}"
    read -rp "Press Enter to return..."
}


# ==================================================
# STUDENT MANAGEMENT MODULE
# ==================================================

student_exists()
{
    awk -F'|' -v id="$1" '$1 == id {found=1} END {exit !found}' "$STUDENT_FILE"
}

valid_field()
{
    [[ -n "$1" && "$1" != *"|"* && "$1" != *$'\n'* ]]
}


# ADD STUDENT

add_student()
{
    clear
    echo -e "${CYAN}========== ADD STUDENT ==========${NC}"
    echo

    read -rp "Student ID: " id

    if [[ ! "$id" =~ ^[A-Za-z0-9_-]+$ ]]; then
        echo -e "${RED}Invalid Student ID!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    if student_exists "$id"; then
        echo -e "${RED}Student ID already exists!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    read -rp "Full Name: " name
    read -rp "Phone Number: " phone
    read -rp "Guardian Name: " guardian
    read -rp "Department: " department

    if ! valid_field "$name" ||
       ! valid_field "$phone" ||
       ! valid_field "$guardian" ||
       ! valid_field "$department"; then

        echo -e "${RED}Invalid or empty information!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    printf '%s|%s|%s|%s|%s\n' \
        "$id" "$name" "$phone" "$guardian" "$department" >> "$STUDENT_FILE"

    echo
    echo -e "${GREEN}Student added successfully!${NC}"
    log_activity "Student Added: $id"

    read -rp "Press Enter to continue..."
}


# VIEW STUDENTS

view_students()
{
    clear
    echo -e "${CYAN}========== ALL STUDENTS ==========${NC}"
    echo

    if [[ ! -s "$STUDENT_FILE" ]]; then
        echo -e "${YELLOW}No student records found.${NC}"
    else
        printf '%-12s %-22s %-16s %-22s %-20s\n' \
            "ID" "NAME" "PHONE" "GUARDIAN" "DEPARTMENT"

        echo "------------------------------------------------------------------------------------------"

        while IFS='|' read -r id name phone guardian department
        do
            printf '%-12s %-22s %-16s %-22s %-20s\n' \
                "$id" "$name" "$phone" "$guardian" "$department"
        done < "$STUDENT_FILE"
    fi

    echo
    read -rp "Press Enter to continue..."
}


# SEARCH STUDENT

search_student()
{
    clear
    echo -e "${CYAN}========== SEARCH STUDENT ==========${NC}"
    echo

    read -rp "Enter Student ID: " search_id

    if student_exists "$search_id"; then

        while IFS='|' read -r id name phone guardian department
        do
            if [[ "$id" == "$search_id" ]]; then
                echo
                echo "Student ID : $id"
                echo "Name       : $name"
                echo "Phone      : $phone"
                echo "Guardian   : $guardian"
                echo "Department : $department"
                break
            fi
        done < "$STUDENT_FILE"

    else
        echo -e "${RED}Student not found!${NC}"
    fi

    echo
    read -rp "Press Enter to continue..."
}


# UPDATE STUDENT

update_student()
{
    clear
    echo -e "${CYAN}========== UPDATE STUDENT ==========${NC}"
    echo

    read -rp "Enter Student ID: " update_id

    if ! student_exists "$update_id"; then
        echo -e "${RED}Student not found!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    read -rp "New Full Name: " name
    read -rp "New Phone Number: " phone
    read -rp "New Guardian Name: " guardian
    read -rp "New Department: " department

    if ! valid_field "$name" ||
       ! valid_field "$phone" ||
       ! valid_field "$guardian" ||
       ! valid_field "$department"; then

        echo -e "${RED}Invalid or empty information!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    local temp_file
    temp_file=$(mktemp "$DATA_DIR/students.XXXXXX") || return

    while IFS='|' read -r id old_name old_phone old_guardian old_department
    do
        if [[ "$id" == "$update_id" ]]; then
            printf '%s|%s|%s|%s|%s\n' \
                "$id" "$name" "$phone" "$guardian" "$department" >> "$temp_file"
        else
            printf '%s|%s|%s|%s|%s\n' \
                "$id" "$old_name" "$old_phone" "$old_guardian" "$old_department" >> "$temp_file"
        fi
    done < "$STUDENT_FILE"

    if mv "$temp_file" "$STUDENT_FILE"; then
        echo -e "${GREEN}Student updated successfully!${NC}"
        log_activity "Student Updated: $update_id"
    else
        rm -f "$temp_file"
        echo -e "${RED}Update failed!${NC}"
    fi

    read -rp "Press Enter to continue..."
}


# DELETE STUDENT

delete_student()
{
    clear
    echo -e "${CYAN}========== DELETE STUDENT ==========${NC}"
    echo

    read -rp "Enter Student ID: " delete_id

    if ! student_exists "$delete_id"; then
        echo -e "${RED}Student not found!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    read -rp "Confirm deletion (y/n): " confirm

    if [[ "$confirm" != "y" && "$confirm" != "Y" ]]; then
        echo "Deletion cancelled."
        read -rp "Press Enter to continue..."
        return
    fi

    local temp_file
    temp_file=$(mktemp "$DATA_DIR/students.XXXXXX") || return

    while IFS='|' read -r id name phone guardian department
    do
        if [[ "$id" != "$delete_id" ]]; then
            printf '%s|%s|%s|%s|%s\n' \
                "$id" "$name" "$phone" "$guardian" "$department" >> "$temp_file"
        fi
    done < "$STUDENT_FILE"

    if mv "$temp_file" "$STUDENT_FILE"; then
        echo -e "${GREEN}Student deleted successfully!${NC}"
        log_activity "Student Deleted: $delete_id"
    else
        rm -f "$temp_file"
        echo -e "${RED}Deletion failed!${NC}"
    fi

    read -rp "Press Enter to continue..."
}


# STUDENT MANAGEMENT MENU

student_management()
{
    while true
    do
        clear

        echo -e "${CYAN}"
        echo "======================================"
        echo "          STUDENT MANAGEMENT"
        echo "======================================"
        echo -e "${NC}"

        echo "1. Add Student"
        echo "2. View All Students"
        echo "3. Search Student"
        echo "4. Update Student"
        echo "5. Delete Student"
        echo "6. Back to Dashboard"
        echo

        read -rp "Enter your choice: " choice

        case "$choice" in
            1) add_student ;;
            2) view_students ;;
            3) search_student ;;
            4) update_student ;;
            5) delete_student ;;
            6) break ;;
            *)
                echo -e "${RED}Invalid choice!${NC}"
                read -rp "Press Enter to continue..."
                ;;
        esac
    done
}


# ==================================================
# ROOM MANAGEMENT MODULE
# ==================================================

room_exists()
{
    awk -F'|' -v id="$1" '$1 == id {found=1} END {exit !found}' "$ROOM_FILE"
}


# ADD ROOM

add_room()
{
    clear
    echo -e "${CYAN}========== ADD ROOM ==========${NC}"
    echo

    read -rp "Room ID: " id

    if [[ ! "$id" =~ ^[A-Za-z0-9_-]+$ ]]; then
        echo -e "${RED}Invalid Room ID!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    if room_exists "$id"; then
        echo -e "${RED}Room already exists!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    read -rp "Room Type (Single/Double/Triple): " type
    read -rp "Floor Number: " floor
    read -rp "Total Beds: " capacity

    if [[ ! "$capacity" =~ ^[1-9][0-9]*$ ]] ||
       [[ ! "$floor" =~ ^[0-9]+$ ]]; then
        echo -e "${RED}Invalid floor or bed capacity!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    case "${type,,}" in
        single) type="Single"
            [[ "$capacity" -eq 1 ]] || {
                echo "Single room must have 1 bed."
                read -rp "Press Enter to continue..."
                return
            } ;;
        double) type="Double"
            [[ "$capacity" -eq 2 ]] || {
                echo "Double room must have 2 beds."
                read -rp "Press Enter to continue..."
                return
            } ;;
        triple) type="Triple"
            [[ "$capacity" -eq 3 ]] || {
                echo "Triple room must have 3 beds."
                read -rp "Press Enter to continue..."
                return
            } ;;
        *)
            echo -e "${RED}Invalid room type!${NC}"
            read -rp "Press Enter to continue..."
            return
            ;;
    esac

    printf '%s|%s|%s|%s\n' \
        "$id" "$type" "$floor" "$capacity" >> "$ROOM_FILE"

    echo
    echo -e "${GREEN}Room added successfully!${NC}"
    log_activity "Room Added: $id"

    read -rp "Press Enter to continue..."
}

# ==================================================
# ROOM MANAGEMENT - REMAINING FUNCTIONS
# ==================================================

# VIEW ALL ROOMS

view_rooms()
{
    clear
    echo -e "${CYAN}========== ALL ROOMS ==========${NC}"
    echo

    if [[ ! -s "$ROOM_FILE" ]]; then
        echo "No rooms found."
    else
        printf '%-15s %-15s %-15s %-15s\n' \
            "ROOM ID" "TYPE" "FLOOR" "TOTAL BEDS"

        echo "----------------------------------------------------"

        while IFS='|' read -r id type floor capacity
        do
            printf '%-15s %-15s %-15s %-15s\n' \
                "$id" "$type" "$floor" "$capacity"
        done < "$ROOM_FILE"
    fi

    echo
    read -rp "Press Enter to continue..."
}

# SEARCH ROOM

search_room()
{
    clear
    echo -e "${CYAN}========== SEARCH ROOM ==========${NC}"
    echo

    read -rp "Enter Room ID: " search_id

    if room_exists "$search_id"; then
        while IFS='|' read -r id type floor capacity
        do
            if [[ "$id" == "$search_id" ]]; then
                echo
                echo "Room ID    : $id"
                echo "Room Type  : $type"
                echo "Floor      : $floor"
                echo "Total Beds : $capacity"
                break
            fi
        done < "$ROOM_FILE"
    else
        echo -e "${RED}Room not found!${NC}"
    fi

    echo
    read -rp "Press Enter to continue..."
}

# UPDATE ROOM

update_room()
{
    clear
    echo -e "${CYAN}========== UPDATE ROOM ==========${NC}"
    echo

    read -rp "Enter Room ID: " update_id

    if ! room_exists "$update_id"; then
        echo -e "${RED}Room not found!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    read -rp "New Room Type (Single/Double/Triple): " type
    read -rp "New Floor Number: " floor
    read -rp "New Total Beds: " capacity

    if [[ ! "$floor" =~ ^[0-9]+$ ]] ||
       [[ ! "$capacity" =~ ^[1-9][0-9]*$ ]]; then
        echo -e "${RED}Invalid floor or capacity!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    case "${type,,}" in
        single)
            type="Single"
            [[ "$capacity" -eq 1 ]] || {
                echo "Single room must have 1 bed."
                read -rp "Press Enter to continue..."
                return
            } ;;
        double)
            type="Double"
            [[ "$capacity" -eq 2 ]] || {
                echo "Double room must have 2 beds."
                read -rp "Press Enter to continue..."
                return
            } ;;
        triple)
            type="Triple"
            [[ "$capacity" -eq 3 ]] || {
                echo "Triple room must have 3 beds."
                read -rp "Press Enter to continue..."
                return
            } ;;
        *)
            echo -e "${RED}Invalid room type!${NC}"
            read -rp "Press Enter to continue..."
            return
            ;;
    esac

    local occupied=0

    if [[ -s "$ALLOCATION_FILE" ]]; then
        occupied=$(awk -F'|' -v room="$update_id" \
            '$3 == room && $5 == "Active" {count++}
             END {print count+0}' "$ALLOCATION_FILE")
    fi

    if (( capacity < occupied )); then
        echo -e "${RED}Capacity cannot be less than occupied beds ($occupied).${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    local temp_file
    temp_file=$(mktemp "$DATA_DIR/rooms.XXXXXX") || return

    while IFS='|' read -r id old_type old_floor old_capacity
    do
        if [[ "$id" == "$update_id" ]]; then
            printf '%s|%s|%s|%s\n' \
                "$id" "$type" "$floor" "$capacity" >> "$temp_file"
        else
            printf '%s|%s|%s|%s\n' \
                "$id" "$old_type" "$old_floor" "$old_capacity" >> "$temp_file"
        fi
    done < "$ROOM_FILE"

    if mv "$temp_file" "$ROOM_FILE"; then
        echo -e "${GREEN}Room updated successfully!${NC}"
        log_activity "Room Updated: $update_id"
    else
        rm -f "$temp_file"
        echo -e "${RED}Update failed!${NC}"
    fi

    read -rp "Press Enter to continue..."
}

# DELETE ROOM

delete_room()
{
    clear
    echo -e "${CYAN}========== DELETE ROOM ==========${NC}"
    echo

    read -rp "Enter Room ID: " delete_id

    if ! room_exists "$delete_id"; then
        echo -e "${RED}Room not found!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    if [[ -s "$ALLOCATION_FILE" ]] &&
       awk -F'|' -v room="$delete_id" \
       '$3 == room && $5 == "Active" {found=1}
        END {exit !found}' "$ALLOCATION_FILE"; then

        echo -e "${RED}Room has active allocations. Cannot delete!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    read -rp "Confirm deletion (y/n): " confirm

    if [[ "$confirm" != "y" && "$confirm" != "Y" ]]; then
        echo "Deletion cancelled."
        read -rp "Press Enter to continue..."
        return
    fi

    local temp_file
    temp_file=$(mktemp "$DATA_DIR/rooms.XXXXXX") || return

    while IFS='|' read -r id type floor capacity
    do
        if [[ "$id" != "$delete_id" ]]; then
            printf '%s|%s|%s|%s\n' \
                "$id" "$type" "$floor" "$capacity" >> "$temp_file"
        fi
    done < "$ROOM_FILE"

    if mv "$temp_file" "$ROOM_FILE"; then
        echo -e "${GREEN}Room deleted successfully!${NC}"
        log_activity "Room Deleted: $delete_id"
    else
        rm -f "$temp_file"
        echo -e "${RED}Deletion failed!${NC}"
    fi

    read -rp "Press Enter to continue..."
}

# ROOM MANAGEMENT MENU

room_management()
{
    while true
    do
        clear

        echo -e "${CYAN}"
        echo "======================================"
        echo "           ROOM MANAGEMENT"
        echo "======================================"
        echo -e "${NC}"

        echo "1. Add Room"
        echo "2. View All Rooms"
        echo "3. Search Room"
        echo "4. Update Room"
        echo "5. Delete Room"
        echo "6. Back to Dashboard"
        echo

        read -rp "Enter your choice: " choice

        case "$choice" in
            1) add_room ;;
            2) view_rooms ;;
            3) search_room ;;
            4) update_room ;;
            5) delete_room ;;
            6) break ;;
            *)
                echo -e "${RED}Invalid choice!${NC}"
                read -rp "Press Enter to continue..."
                ;;
        esac
    done
}


# ==================================================
# ROOM ALLOCATION MODULE
# ==================================================

ALLOCATION_FILE="$DATA_DIR/allocations.txt"
touch "$ALLOCATION_FILE"

# CHECK ACTIVE STUDENT ALLOCATION

student_has_allocation()
{
    awk -F'|' -v id="$1" \
    '$2 == id && $5 == "Active" {found=1}
     END {exit !found}' "$ALLOCATION_FILE"
}

# COUNT OCCUPIED BEDS

room_occupied_beds()
{
    awk -F'|' -v room="$1" \
    '$3 == room && $5 == "Active" {count++}
     END {print count+0}' "$ALLOCATION_FILE"
}

# GENERATE ALLOCATION ID

generate_allocation_id()
{
    local number

    number=$(awk -F'|' '
    $1 ~ /^A[0-9]+$/ {
        n=substr($1,2)+0
        if(n>max) max=n
    }
    END {print max+1}' "$ALLOCATION_FILE")

    printf "A%03d" "$number"
}

# ALLOCATE ROOM

allocate_room()
{
    clear

    echo -e "${CYAN}========== ALLOCATE ROOM ==========${NC}"
    echo

    read -rp "Enter Student ID: " student_id

    if ! awk -F'|' -v id="$student_id" \
        '$1 == id {found=1} END {exit !found}' "$STUDENT_FILE"; then

        echo -e "${RED}Student not found!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    if student_has_allocation "$student_id"; then
        echo -e "${RED}Student already has an active room!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    read -rp "Enter Room ID: " room_id

    if ! room_exists "$room_id"; then
        echo -e "${RED}Room not found!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    local capacity occupied available

    capacity=$(awk -F'|' -v id="$room_id" \
        '$1 == id {print $4; exit}' "$ROOM_FILE")

    occupied=$(room_occupied_beds "$room_id")
    available=$((capacity - occupied))

    if (( available <= 0 )); then
        echo -e "${RED}Room is already full!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    echo
    echo "Available Beds: $available"
    echo

    read -rp "Confirm Allocation (y/n): " confirm

    if [[ "$confirm" != "y" && "$confirm" != "Y" ]]; then
        echo "Allocation cancelled."
        read -rp "Press Enter to continue..."
        return
    fi

    local allocation_id
    allocation_id=$(generate_allocation_id)

    printf '%s|%s|%s|%s|Active\n' \
        "$allocation_id" "$student_id" "$room_id" \
        "$(date +%Y-%m-%d)" >> "$ALLOCATION_FILE"

    echo
    echo -e "${GREEN}Room allocated successfully!${NC}"
    echo "Allocation ID: $allocation_id"

    log_activity "Room Allocated: Student $student_id, Room $room_id, Allocation $allocation_id"

    read -rp "Press Enter to continue..."
}

# VIEW ALL ALLOCATIONS

view_allocations()
{
    clear

    echo -e "${CYAN}========== ALL ALLOCATIONS ==========${NC}"
    echo

    if [[ ! -s "$ALLOCATION_FILE" ]]; then
        echo "No allocations found."
    else
        printf '%-15s %-15s %-15s %-15s %-15s\n' \
            "ALLOC ID" "STUDENT ID" "ROOM ID" "DATE" "STATUS"

        echo "----------------------------------------------------------------"

        while IFS='|' read -r aid sid rid date status
        do
            printf '%-15s %-15s %-15s %-15s %-15s\n' \
                "$aid" "$sid" "$rid" "$date" "$status"
        done < "$ALLOCATION_FILE"
    fi

    echo
    read -rp "Press Enter to continue..."
}

# SEARCH ALLOCATION

search_allocation()
{
    clear

    echo -e "${CYAN}========== SEARCH ALLOCATION ==========${NC}"
    echo

    read -rp "Enter Allocation ID: " search_id

    if awk -F'|' -v id="$search_id" \
        '$1 == id {found=1} END {exit !found}' "$ALLOCATION_FILE"; then

        while IFS='|' read -r aid sid rid date status
        do
            if [[ "$aid" == "$search_id" ]]; then
                echo
                echo "Allocation ID : $aid"
                echo "Student ID    : $sid"
                echo "Room ID       : $rid"
                echo "Date          : $date"
                echo "Status        : $status"
                break
            fi
        done < "$ALLOCATION_FILE"

    else
        echo -e "${RED}Allocation not found!${NC}"
    fi

    echo
    read -rp "Press Enter to continue..."
}

# VACATE ROOM

vacate_room()
{
    clear

    echo -e "${CYAN}========== VACATE ROOM ==========${NC}"
    echo

    read -rp "Enter Allocation ID: " allocation_id

    if ! awk -F'|' -v id="$allocation_id" \
        '$1 == id && $5 == "Active" {found=1}
         END {exit !found}' "$ALLOCATION_FILE"; then

        echo -e "${RED}Active allocation not found!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    read -rp "Confirm room vacation (y/n): " confirm

    if [[ "$confirm" != "y" && "$confirm" != "Y" ]]; then
        echo "Operation cancelled."
        read -rp "Press Enter to continue..."
        return
    fi

    local temp_file
    temp_file=$(mktemp "$DATA_DIR/allocations.XXXXXX") || return

    local student_id room_id

    while IFS='|' read -r aid sid rid date status
    do
        if [[ "$aid" == "$allocation_id" && "$status" == "Active" ]]; then
            printf '%s|%s|%s|%s|Vacated\n' \
                "$aid" "$sid" "$rid" "$date" >> "$temp_file"
            student_id="$sid"
            room_id="$rid"
        else
            printf '%s|%s|%s|%s|%s\n' \
                "$aid" "$sid" "$rid" "$date" "$status" >> "$temp_file"
        fi
    done < "$ALLOCATION_FILE"

    if mv "$temp_file" "$ALLOCATION_FILE"; then
        echo -e "${GREEN}Room vacated successfully!${NC}"
        log_activity "Room Vacated: Student $student_id, Room $room_id, Allocation $allocation_id"
    else
        rm -f "$temp_file"
        echo -e "${RED}Operation failed!${NC}"
    fi

    read -rp "Press Enter to continue..."
}

# CHECK AVAILABLE BEDS

available_beds()
{
    clear

    echo -e "${CYAN}========== AVAILABLE BEDS ==========${NC}"
    echo

    if [[ ! -s "$ROOM_FILE" ]]; then
        echo "No rooms found."
        read -rp "Press Enter to continue..."
        return
    fi

    printf '%-15s %-15s %-15s %-15s\n' \
        "ROOM ID" "TYPE" "CAPACITY" "AVAILABLE"

    echo "------------------------------------------------------------"

    while IFS='|' read -r id type floor capacity
    do
        [[ -z "$id" ]] && continue

        local occupied available

        occupied=$(room_occupied_beds "$id")
        available=$((capacity - occupied))

        printf '%-15s %-15s %-15s %-15s\n' \
            "$id" "$type" "$capacity" "$available"

    done < "$ROOM_FILE"

    echo
    read -rp "Press Enter to continue..."
}

# ROOM ALLOCATION MENU

room_allocation()
{
    while true
    do
        clear

        echo -e "${CYAN}"
        echo "======================================"
        echo "           ROOM ALLOCATION"
        echo "======================================"
        echo -e "${NC}"

        echo "1. Allocate Room"
        echo "2. View All Allocations"
        echo "3. Search Allocation"
        echo "4. Vacate Room"
        echo "5. Check Available Beds"
        echo "6. Back to Dashboard"
        echo

        read -rp "Enter your choice: " choice

        case "$choice" in
            1) allocate_room ;;
            2) view_allocations ;;
            3) search_allocation ;;
            4) vacate_room ;;
            5) available_beds ;;
            6) break ;;
            *)
                echo -e "${RED}Invalid choice!${NC}"
                read -rp "Press Enter to continue..."
                ;;
        esac
    done
}


# ==================================================
# END ROOM ALLOCATION MODULE
# ==================================================


# ==================================================
# FEE MANAGEMENT MODULE
# ==================================================

FEE_FILE="$DATA_DIR/fees.txt"
touch "$FEE_FILE"

# CHECK EXISTING FEE RECORD

fee_exists()
{
    awk -F'|' -v id="$1" \
    '$1 == id {found=1} END {exit !found}' "$FEE_FILE"
}

# CHECK STUDENT FEE RECORD

student_fee_exists()
{
    awk -F'|' -v id="$1" \
    '$2 == id {found=1} END {exit !found}' "$FEE_FILE"
}

# GENERATE FEE ID

generate_fee_id()
{
    local number

    number=$(awk -F'|' '
    $1 ~ /^F[0-9]+$/ {
        n=substr($1,2)+0
        if(n>max) max=n
    }
    END {print max+1}' "$FEE_FILE")

    printf "F%03d" "$number"
}

# DETERMINE PAYMENT STATUS

get_fee_status()
{
    local total="$1"
    local paid="$2"

    if (( paid == total )); then
        echo "Paid"
    elif (( paid > 0 )); then
        echo "Partial"
    else
        echo "Pending"
    fi
}

# ADD FEE RECORD

add_fee()
{
    clear

    echo -e "${CYAN}========== ADD FEE RECORD ==========${NC}"
    echo

    read -rp "Enter Student ID: " student_id

    if ! awk -F'|' -v id="$student_id" \
        '$1 == id {found=1} END {exit !found}' "$STUDENT_FILE"; then

        echo -e "${RED}Student not found!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    if student_fee_exists "$student_id"; then
        echo -e "${RED}Fee record already exists for this student!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    read -rp "Enter Total Fee Amount: " total_fee

    if [[ ! "$total_fee" =~ ^[0-9]+$ ]] || (( total_fee <= 0 )); then
        echo -e "${RED}Invalid fee amount!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    read -rp "Enter Initial Paid Amount: " paid_amount

    if [[ ! "$paid_amount" =~ ^[0-9]+$ ]] ||
       (( paid_amount > total_fee )); then
        echo -e "${RED}Invalid paid amount!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    local due_amount status fee_id

    due_amount=$((total_fee - paid_amount))
    status=$(get_fee_status "$total_fee" "$paid_amount")
    fee_id=$(generate_fee_id)

    printf '%s|%s|%s|%s|%s|%s|%s\n' \
        "$fee_id" "$student_id" "$total_fee" "$paid_amount" \
        "$due_amount" "$(date +%Y-%m-%d)" "$status" >> "$FEE_FILE"

    echo
    echo -e "${GREEN}Fee record added successfully!${NC}"
    echo "Fee ID: $fee_id"
    echo "Remaining Due: Rs. $due_amount"

    log_activity "Fee Record Added: $fee_id for Student $student_id"

    read -rp "Press Enter to continue..."
}

# ==================================================
# FEE MANAGEMENT - REMAINING FUNCTIONS
# ==================================================

# VIEW ALL FEES

view_fees()
{
    clear

    echo -e "${CYAN}========== ALL FEE RECORDS ==========${NC}"
    echo

    if [[ ! -s "$FEE_FILE" ]]; then
        echo "No fee records found."
    else
        printf '%-10s %-12s %-12s %-12s %-12s %-15s %-10s\n' \
            "FEE ID" "STUDENT ID" "TOTAL" "PAID" "DUE" "DATE" "STATUS"

        echo "--------------------------------------------------------------------------------"

        while IFS='|' read -r fid sid total paid due date status
        do
            printf '%-10s %-12s %-12s %-12s %-12s %-15s %-10s\n' \
                "$fid" "$sid" "$total" "$paid" "$due" "$date" "$status"
        done < "$FEE_FILE"
    fi

    echo
    read -rp "Press Enter to continue..."
}

# SEARCH FEE

search_fee()
{
    clear

    echo -e "${CYAN}========== SEARCH FEE ==========${NC}"
    echo

    read -rp "Enter Fee ID: " search_id

    if ! fee_exists "$search_id"; then
        echo -e "${RED}Fee record not found!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    while IFS='|' read -r fid sid total paid due date status
    do
        if [[ "$fid" == "$search_id" ]]; then
            echo
            echo "Fee ID      : $fid"
            echo "Student ID  : $sid"
            echo "Total Fee   : Rs. $total"
            echo "Paid Amount : Rs. $paid"
            echo "Due Amount  : Rs. $due"
            echo "Date        : $date"
            echo "Status      : $status"
            break
        fi
    done < "$FEE_FILE"

    echo
    read -rp "Press Enter to continue..."
}

# UPDATE FEE

update_fee()
{
    clear

    echo -e "${CYAN}========== UPDATE FEE ==========${NC}"
    echo

    read -rp "Enter Fee ID: " fee_id

    if ! fee_exists "$fee_id"; then
        echo -e "${RED}Fee record not found!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    local old_total paid new_total due status

    IFS='|' read -r _ _ old_total paid _ _ _ < <(
        awk -F'|' -v id="$fee_id" '$1 == id {print; exit}' "$FEE_FILE"
    )

    echo "Current Total Fee: Rs. $old_total"
    echo "Already Paid: Rs. $paid"

    read -rp "Enter New Total Fee: " new_total

    if [[ ! "$new_total" =~ ^[0-9]+$ ]] ||
       (( new_total <= 0 || new_total < paid )); then
        echo -e "${RED}Invalid fee amount! New total cannot be less than paid amount.${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    due=$((new_total - paid))
    status=$(get_fee_status "$new_total" "$paid")

    local temp_file
    temp_file=$(mktemp "$DATA_DIR/fees.XXXXXX") || return

    while IFS='|' read -r fid sid total old_paid old_due date old_status
    do
        if [[ "$fid" == "$fee_id" ]]; then
            printf '%s|%s|%s|%s|%s|%s|%s\n' \
                "$fid" "$sid" "$new_total" "$paid" "$due" \
                "$date" "$status" >> "$temp_file"
        else
            printf '%s|%s|%s|%s|%s|%s|%s\n' \
                "$fid" "$sid" "$total" "$old_paid" "$old_due" \
                "$date" "$old_status" >> "$temp_file"
        fi
    done < "$FEE_FILE"

    if mv "$temp_file" "$FEE_FILE"; then
        echo -e "${GREEN}Fee record updated successfully!${NC}"
        log_activity "Fee Record Updated: $fee_id"
    else
        rm -f "$temp_file"
        echo -e "${RED}Update failed!${NC}"
    fi

    read -rp "Press Enter to continue..."
}

# RECORD FEE PAYMENT

record_fee_payment()
{
    clear

    echo -e "${CYAN}========== RECORD FEE PAYMENT ==========${NC}"
    echo

    read -rp "Enter Fee ID: " fee_id

    if ! fee_exists "$fee_id"; then
        echo -e "${RED}Fee record not found!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    local total paid due date status payment new_paid new_due new_status

    IFS='|' read -r _ _ total paid due date status < <(
        awk -F'|' -v id="$fee_id" '$1 == id {print; exit}' "$FEE_FILE"
    )

    echo
    echo "Total Fee   : Rs. $total"
    echo "Paid Amount : Rs. $paid"
    echo "Due Amount  : Rs. $due"
    echo "Status      : $status"
    echo

    if (( due == 0 )); then
        echo -e "${GREEN}This fee is already fully paid!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    read -rp "Enter Payment Amount: " payment

    if [[ ! "$payment" =~ ^[0-9]+$ ]] ||
       (( payment <= 0 || payment > due )); then
        echo -e "${RED}Invalid payment amount!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    new_paid=$((paid + payment))
    new_due=$((total - new_paid))
    new_status=$(get_fee_status "$total" "$new_paid")

    local temp_file
    temp_file=$(mktemp "$DATA_DIR/fees.XXXXXX") || return

    while IFS='|' read -r fid sid old_total old_paid old_due old_date old_status
    do
        if [[ "$fid" == "$fee_id" ]]; then
            printf '%s|%s|%s|%s|%s|%s|%s\n' \
                "$fid" "$sid" "$total" "$new_paid" "$new_due" \
                "$(date +%Y-%m-%d)" "$new_status" >> "$temp_file"
        else
            printf '%s|%s|%s|%s|%s|%s|%s\n' \
                "$fid" "$sid" "$old_total" "$old_paid" "$old_due" \
                "$old_date" "$old_status" >> "$temp_file"
        fi
    done < "$FEE_FILE"

    if mv "$temp_file" "$FEE_FILE"; then
        echo
        echo -e "${GREEN}Payment recorded successfully!${NC}"
        echo "Paid Amount: Rs. $new_paid"
        echo "Remaining Due: Rs. $new_due"
        echo "Status: $new_status"

        log_activity "Fee Payment Recorded: $fee_id, Payment Rs. $payment"
    else
        rm -f "$temp_file"
        echo -e "${RED}Payment update failed!${NC}"
    fi

    read -rp "Press Enter to continue..."
}

# DELETE FEE RECORD

delete_fee()
{
    clear

    echo -e "${CYAN}========== DELETE FEE RECORD ==========${NC}"
    echo

    read -rp "Enter Fee ID: " fee_id

    if ! fee_exists "$fee_id"; then
        echo -e "${RED}Fee record not found!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    read -rp "Confirm deletion (y/n): " confirm

    if [[ "$confirm" != "y" && "$confirm" != "Y" ]]; then
        echo "Deletion cancelled."
        read -rp "Press Enter to continue..."
        return
    fi

    local temp_file
    temp_file=$(mktemp "$DATA_DIR/fees.XXXXXX") || return

    while IFS='|' read -r fid sid total paid due date status
    do
        if [[ "$fid" != "$fee_id" ]]; then
            printf '%s|%s|%s|%s|%s|%s|%s\n' \
                "$fid" "$sid" "$total" "$paid" "$due" \
                "$date" "$status" >> "$temp_file"
        fi
    done < "$FEE_FILE"

    if mv "$temp_file" "$FEE_FILE"; then
        echo -e "${GREEN}Fee record deleted successfully!${NC}"
        log_activity "Fee Record Deleted: $fee_id"
    else
        rm -f "$temp_file"
        echo -e "${RED}Deletion failed!${NC}"
    fi

    read -rp "Press Enter to continue..."
}

# FEE MANAGEMENT MENU

fee_management()
{
    while true
    do
        clear

        echo -e "${CYAN}"
        echo "======================================"
        echo "            FEE MANAGEMENT"
        echo "======================================"
        echo -e "${NC}"

        echo "1. Add Fee Record"
        echo "2. View All Fees"
        echo "3. Search Fee"
        echo "4. Update Fee"
        echo "5. Record Fee Payment"
        echo "6. Delete Fee Record"
        echo "7. Back to Dashboard"
        echo

        read -rp "Enter your choice: " choice

        case "$choice" in
            1) add_fee ;;
            2) view_fees ;;
            3) search_fee ;;
            4) update_fee ;;
            5) record_fee_payment ;;
            6) delete_fee ;;
            7) break ;;
            *)
                echo -e "${RED}Invalid choice!${NC}"
                read -rp "Press Enter to continue..."
                ;;
        esac
    done
}


# ==================================================
# REPORTS & DASHBOARD MODULE
# ==================================================

# DASHBOARD STATISTICS

dashboard_statistics()
{
    local total_students total_rooms total_beds
    local occupied_beds available_beds_count active_allocations
    local total_fee collected_fee pending_fee

    total_students=$(awk 'END {print NR+0}' "$STUDENT_FILE")
    total_rooms=$(awk 'END {print NR+0}' "$ROOM_FILE")

    total_beds=$(awk -F'|' '
    {sum += $4}
    END {print sum+0}' "$ROOM_FILE")

    active_allocations=$(awk -F'|' '
    $5 == "Active" {count++}
    END {print count+0}' "$ALLOCATION_FILE")

    occupied_beds=$active_allocations
    available_beds_count=$((total_beds - occupied_beds))

    total_fee=$(awk -F'|' '
    {sum += $3}
    END {print sum+0}' "$FEE_FILE")

    collected_fee=$(awk -F'|' '
    {sum += $4}
    END {print sum+0}' "$FEE_FILE")

    pending_fee=$(awk -F'|' '
    {sum += $5}
    END {print sum+0}' "$FEE_FILE")

    echo -e "${CYAN}========== HMS DASHBOARD STATISTICS ==========${NC}"
    echo

    printf "%-30s : %s\n" "Total Students" "$total_students"
    printf "%-30s : %s\n" "Total Rooms" "$total_rooms"
    printf "%-30s : %s\n" "Total Beds" "$total_beds"
    printf "%-30s : %s\n" "Occupied Beds" "$occupied_beds"
    printf "%-30s : %s\n" "Available Beds" "$available_beds_count"
    printf "%-30s : %s\n" "Active Allocations" "$active_allocations"

    echo
    echo "---------------- FEE STATISTICS ----------------"

    printf "%-30s : Rs. %s\n" "Total Fee" "$total_fee"
    printf "%-30s : Rs. %s\n" "Collected Fee" "$collected_fee"
    printf "%-30s : Rs. %s\n" "Pending Fee" "$pending_fee"

    echo
}

# INDIVIDUAL STUDENT REPORT

student_report()
{
    clear

    echo -e "${CYAN}========== STUDENT REPORT ==========${NC}"
    echo

    read -rp "Enter Student ID: " student_id

    if ! awk -F'|' -v id="$student_id" \
        '$1 == id {found=1} END {exit !found}' "$STUDENT_FILE"; then

        echo -e "${RED}Student not found!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    echo
    echo "--------------- STUDENT DETAILS ---------------"

    awk -F'|' -v id="$student_id" '
    $1 == id {
        print "Student ID : " $1
        print "Name       : " $2
        print "Phone      : " $3
        print "Guardian   : " $4
        print "Department : " $5
    }' "$STUDENT_FILE"

    echo
    echo "--------------- ROOM DETAILS ---------------"

    if awk -F'|' -v id="$student_id" \
        '$2 == id && $5 == "Active" {found=1}
         END {exit !found}' "$ALLOCATION_FILE"; then

        awk -F'|' -v id="$student_id" '
        $2 == id && $5 == "Active" {
            print "Allocation ID : " $1
            print "Room ID       : " $3
            print "Allocation Date: " $4
            print "Status        : " $5
        }' "$ALLOCATION_FILE"
    else
        echo "No active room allocation."
    fi

    echo
    echo "--------------- FEE DETAILS ---------------"

    if student_fee_exists "$student_id"; then
        awk -F'|' -v id="$student_id" '
        $2 == id {
            print "Fee ID      : " $1
            print "Total Fee   : Rs. " $3
            print "Paid Amount : Rs. " $4
            print "Due Amount  : Rs. " $5
            print "Date        : " $6
            print "Status      : " $7
        }' "$FEE_FILE"
    else
        echo "No fee record found."
    fi

    echo
    read -rp "Press Enter to continue..."
}

# ROOM OCCUPANCY REPORT

room_occupancy_report()
{
    clear

    echo -e "${CYAN}========== ROOM OCCUPANCY REPORT ==========${NC}"
    echo

    if [[ ! -s "$ROOM_FILE" ]]; then
        echo "No rooms found."
        read -rp "Press Enter to continue..."
        return
    fi

    printf '%-15s %-15s %-15s %-15s %-15s\n' \
        "ROOM ID" "TYPE" "CAPACITY" "OCCUPIED" "AVAILABLE"

    echo "--------------------------------------------------------------------------"

    while IFS='|' read -r id type floor capacity
    do
        [[ -z "$id" ]] && continue

        local occupied available

        occupied=$(room_occupied_beds "$id")
        available=$((capacity - occupied))

        printf '%-15s %-15s %-15s %-15s %-15s\n' \
            "$id" "$type" "$capacity" "$occupied" "$available"

    done < "$ROOM_FILE"

    echo
    read -rp "Press Enter to continue..."
}

# FEE SUMMARY REPORT

fee_summary_report()
{
    clear

    echo -e "${CYAN}========== FEE SUMMARY REPORT ==========${NC}"
    echo

    local total_fee collected_fee pending_fee
    local paid_records partial_records pending_records

    total_fee=$(awk -F'|' '{sum += $3} END {print sum+0}' "$FEE_FILE")
    collected_fee=$(awk -F'|' '{sum += $4} END {print sum+0}' "$FEE_FILE")
    pending_fee=$(awk -F'|' '{sum += $5} END {print sum+0}' "$FEE_FILE")

    paid_records=$(awk -F'|' '$7 == "Paid" {count++} END {print count+0}' "$FEE_FILE")
    partial_records=$(awk -F'|' '$7 == "Partial" {count++} END {print count+0}' "$FEE_FILE")
    pending_records=$(awk -F'|' '$7 == "Pending" {count++} END {print count+0}' "$FEE_FILE")

    echo "Total Fee Amount       : Rs. $total_fee"
    echo "Collected Fee Amount   : Rs. $collected_fee"
    echo "Pending Fee Amount     : Rs. $pending_fee"

    echo
    echo "Paid Records            : $paid_records"
    echo "Partial Payment Records : $partial_records"
    echo "Pending Records         : $pending_records"

    echo
    read -rp "Press Enter to continue..."
}

# REPORTS MENU

reports_menu()
{
    while true
    do
        clear

        echo -e "${CYAN}"
        echo "======================================"
        echo "             REPORTS"
        echo "======================================"
        echo -e "${NC}"

        echo "1. Dashboard Statistics"
        echo "2. Individual Student Report"
        echo "3. Room Occupancy Report"
        echo "4. Fee Summary Report"
        echo "5. Back to Dashboard"
        echo

        read -rp "Enter your choice: " choice

        case "$choice" in
            1)
                clear
                dashboard_statistics
                read -rp "Press Enter to continue..."
                ;;
            2) student_report ;;
            3) room_occupancy_report ;;
            4) fee_summary_report ;;
            5) break ;;
            *)
                echo -e "${RED}Invalid choice!${NC}"
                read -rp "Press Enter to continue..."
                ;;
        esac
    done
}

# ==================================================
# BACKUP & RESTORE MODULE
# ==================================================

BACKUP_DIR="$BASE_DIR/backups"
mkdir -p "$BACKUP_DIR"

# CREATE BACKUP

create_backup()
{
    clear

    echo -e "${CYAN}========== CREATE BACKUP ==========${NC}"
    echo

    local backup_name backup_path

    backup_name="HMS_Backup_$(date +%Y%m%d_%H%M%S)"
    backup_path="$BACKUP_DIR/$backup_name"

    mkdir -p "$backup_path"

    local files=(
        "users.txt"
        "students.txt"
        "rooms.txt"
        "allocations.txt"
        "fees.txt"
    )

    local file
    local failed=0

    for file in "${files[@]}"
    do
        if [[ -f "$DATA_DIR/$file" ]]; then
            if ! cp "$DATA_DIR/$file" "$backup_path/"; then
                failed=1
                break
            fi
        else
            touch "$backup_path/$file"
        fi
    done

    if (( failed == 0 )); then
        echo -e "${GREEN}Backup created successfully!${NC}"
        echo "Backup Name: $backup_name"
        log_activity "Backup Created: $backup_name"
    else
        echo -e "${RED}Backup creation failed!${NC}"
        rm -rf "$backup_path"
    fi

    echo
    read -rp "Press Enter to continue..."
}

# VIEW BACKUPS

view_backups()
{
    clear

    echo -e "${CYAN}========== AVAILABLE BACKUPS ==========${NC}"
    echo

    local found=0
    local backup

    for backup in "$BACKUP_DIR"/HMS_Backup_*
    do
        [[ -d "$backup" ]] || continue

        echo "$(basename "$backup")"
        found=1
    done

    if (( found == 0 )); then
        echo "No backups available."
    fi

    echo
    read -rp "Press Enter to continue..."
}

# RESTORE BACKUP

restore_backup()
{
    clear

    echo -e "${CYAN}========== RESTORE BACKUP ==========${NC}"
    echo

    read -rp "Enter Backup Folder Name: " backup_name

    if [[ -z "$backup_name" ||
          "$backup_name" == */* ||
          "$backup_name" != HMS_Backup_* ]]; then

        echo -e "${RED}Invalid backup name!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    local backup_path="$BACKUP_DIR/$backup_name"

    if [[ ! -d "$backup_path" ]]; then
        echo -e "${RED}Backup not found!${NC}"
        read -rp "Press Enter to continue..."
        return
    fi

    local files=(
        "users.txt"
        "students.txt"
        "rooms.txt"
        "allocations.txt"
        "fees.txt"
    )

    local file

    for file in "${files[@]}"
    do
        if [[ ! -f "$backup_path/$file" ]]; then
            echo -e "${RED}Backup is incomplete! Missing: $file${NC}"
            read -rp "Press Enter to continue..."
            return
        fi
    done

    echo
    echo -e "${YELLOW}WARNING: Current data will be replaced!${NC}"
    read -rp "Are you sure you want to restore? (y/n): " confirm

    if [[ "$confirm" != "y" && "$confirm" != "Y" ]]; then
        echo "Restore cancelled."
        read -rp "Press Enter to continue..."
        return
    fi

    # Create safety backup before restoring

    local safety_name
    safety_name="HMS_Backup_Before_Restore_$(date +%Y%m%d_%H%M%S)"
    local safety_path="$BACKUP_DIR/$safety_name"

    mkdir -p "$safety_path"

    for file in "${files[@]}"
    do
        if ! cp "$DATA_DIR/$file" "$safety_path/"; then
            echo -e "${RED}Could not create safety backup. Restore cancelled.${NC}"
            rm -rf "$safety_path"
            read -rp "Press Enter to continue..."
            return
        fi
    done

    local restore_temp
    restore_temp=$(mktemp -d "$DATA_DIR/restore.XXXXXX") || {
        echo "Unable to prepare restore."
        read -rp "Press Enter to continue..."
        return
    }

    for file in "${files[@]}"
    do
        if ! cp "$backup_path/$file" "$restore_temp/$file"; then
            rm -rf "$restore_temp"
            echo -e "${RED}Restore preparation failed!${NC}"
            read -rp "Press Enter to continue..."
            return
        fi
    done

    local failed=0

    for file in "${files[@]}"
    do
        if ! mv "$restore_temp/$file" "$DATA_DIR/$file"; then
            failed=1
            break
        fi
    done

    rm -rf "$restore_temp"

    if (( failed == 0 )); then
        echo -e "${GREEN}Backup restored successfully!${NC}"
        log_activity "Backup Restored: $backup_name"
    else
        echo -e "${RED}Restore failed. Safety backup: $safety_name${NC}"
    fi

    read -rp "Press Enter to continue..."
}

# BACKUP & RESTORE MENU

backup_restore_menu()
{
    while true
    do
        clear

        echo -e "${CYAN}"
        echo "======================================"
        echo "          BACKUP & RESTORE"
        echo "======================================"
        echo -e "${NC}"

        echo "1. Create Backup"
        echo "2. View Backups"
        echo "3. Restore Backup"
        echo "4. Back to Dashboard"
        echo

        read -rp "Enter your choice: " choice

        case "$choice" in
            1) create_backup ;;
            2) view_backups ;;
            3) restore_backup ;;
            4) break ;;
            *)
                echo -e "${RED}Invalid choice!${NC}"
                read -rp "Press Enter to continue..."
                ;;
        esac
    done
}


# ==================================================
# ACTIVITY LOGS MODULE
# ==================================================

# VIEW ACTIVITY LOGS

view_activity_logs()
{
    clear

    echo -e "${CYAN}========== ACTIVITY LOGS ==========${NC}"
    echo

    if [[ ! -s "$LOG_FILE" ]]; then
        echo "No activity logs found."
    else
        echo "Showing latest 100 activities:"
        echo "--------------------------------------"

        tail -n 100 "$LOG_FILE"
    fi

    echo
    read -rp "Press Enter to continue..."
}

# SEARCH ACTIVITY LOGS

search_activity_logs()
{
    clear

    echo -e "${CYAN}========== SEARCH ACTIVITY LOGS ==========${NC}"
    echo

    read -rp "Enter keyword to search: " keyword

    if [[ -z "$keyword" ]]; then
        echo -e "${RED}Search keyword cannot be empty!${NC}"
    elif grep -i -- "$keyword" "$LOG_FILE"; then
        :
    else
        echo "No matching activity found."
    fi

    echo
    read -rp "Press Enter to continue..."
}

# ACTIVITY LOGS MENU

activity_logs_menu()
{
    while true
    do
        clear

        echo -e "${CYAN}"
        echo "======================================"
        echo "             ACTIVITY LOGS"
        echo "======================================"
        echo -e "${NC}"

        echo "1. View Activity Logs"
        echo "2. Search Activity Logs"
        echo "3. Back to Dashboard"
        echo

        read -rp "Enter your choice: " choice

        case "$choice" in
            1) view_activity_logs ;;
            2) search_activity_logs ;;
            3) break ;;
            *)
                echo -e "${RED}Invalid choice!${NC}"
                read -rp "Press Enter to continue..."
                ;;
        esac
    done
}


# ==================================================
# ADMIN DASHBOARD
# ==================================================

admin_dashboard()
{
    while true
    do
        clear

        echo -e "${CYAN}"
        echo "======================================"
        echo "        HMS ADMIN DASHBOARD"
        echo "======================================"
        echo -e "${NC}"

        echo "1. Student Management"
        echo "2. Room Management"
        echo "3. Room Allocation"
        echo "4. Fee Management"
        echo "5. Reports"
        echo "6. Backup & Restore"
        echo "7. Activity Logs"
        echo "8. Logout"
        echo

        read -rp "Enter your choice: " choice

        case "$choice" in
            1) student_management ;;
            2) room_management ;;
            3) room_allocation ;;
            4) fee_management ;;
            5) reports_menu ;;
            6) backup_restore_menu ;;
            7) activity_logs_menu ;;
            8)
                log_activity "Admin Logout"
                echo -e "${GREEN}Logged out successfully!${NC}"
                sleep 1
                break
                ;;
            *)
                echo -e "${RED}Invalid choice!${NC}"
                sleep 1
                ;;
        esac
    done
}


# ==================================================
# MAIN MENU
# ==================================================

main_menu()
{
    while true
    do
        clear

        echo -e "${CYAN}"
        echo "======================================"
        echo "       HOSTEL MANAGEMENT SYSTEM"
        echo "======================================"
        echo -e "${NC}"

        echo "1. Admin Login"
        echo "2. Exit"
        echo

        read -rp "Enter your choice: " choice

        case "$choice" in
            1)
                if admin_login; then
                    admin_dashboard
                fi
                ;;
            2)
                echo
                echo -e "${GREEN}Thank you for using HMS!${NC}"
                exit 0
                ;;
            *)
                echo -e "${RED}Invalid choice!${NC}"
                sleep 1
                ;;
        esac
    done
}


# ==================================================
# START HMS APPLICATION
# ==================================================

main_menu

