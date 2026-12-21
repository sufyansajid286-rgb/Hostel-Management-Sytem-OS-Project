
# Hostel Management System (HMS)

## Project Overview
Hostel Management System is a command-line based application developed using Bash Shell Scripting on Ubuntu Linux.

It helps an administrator manage hostel operations through a centralized system.

## Technologies Used
- Ubuntu Linux
- Bash Shell Scripting
- Linux Command-Line Utilities
- Text Files for Data Storage

## Main Features

### 1. Admin Authentication
- Admin Login
- Password Verification
- Secure Password Input

### 2. Student Management
- Add Student
- View Students
- Search Student
- Update Student
- Delete Student

### 3. Room Management
- Add Room
- View Rooms
- Search Room
- Update Room
- Delete Room

### 4. Room Allocation
- Allocate Room
- View Allocations
- Search Allocation
- Vacate Room
- Check Available Beds

### 5. Fee Management
- Add Fee Record
- View Fee Records
- Search Fee
- Update Fee
- Record Fee Payment
- Delete Fee Record

### 6. Reports & Dashboard
- Dashboard Statistics
- Individual Student Report
- Room Occupancy Report
- Fee Summary Report

### 7. Backup & Restore
- Create Backup
- View Backups
- Restore Backup
- Safety Backup Before Restore

### 8. Activity Logs
- Automatic Activity Recording
- View Activity Logs
- Search Activity Logs

## Project Structure

```text
HMS/
├── main.sh
├── README.md
├── data/
│   ├── users.txt
│   ├── students.txt
│   ├── rooms.txt
│   ├── allocations.txt
│   └── fees.txt
├── logs/
│   └── activity.log
└── backups/
```

## How to Run

1. Open the terminal.
2. Navigate to the HMS project directory.
3. Give execution permission:

```bash
chmod +x main.sh
```

4. Run the application:

```bash
./main.sh
```

## Default Admin Credentials

- Username: admin
- Password: admin123

## Data Storage

All application records are stored in text files inside the `data` directory.

Activity records are stored in the `logs` directory, while backups are stored in the `backups` directory.

## Project Purpose

This project demonstrates practical implementation of Operating System concepts, including shell scripting, file handling, command-line utilities, authentication, and data management.

## Developed For
Operating Systems Course Project


