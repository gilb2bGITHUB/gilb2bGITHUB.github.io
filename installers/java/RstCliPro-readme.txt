Intel(R) Rapid Storage Technology (Intel(R) RST) CLI "Pro"
Command Line Utility Readme

Overview:
  - Enabling and disabling Intel(R) Optane(TM) memory acceleration
  - Viewing properties of disks and the Intel(R) Optane(TM) memory volume
  - Resetting Intel(R) Optane(TM) volume metadata

Commands:
  --information (-I)         Display disk, volume, array, and controller info
  --manage (-M)              Manage arrays, volumes and disks
  --delete-all-metadata (-Z) Delete metadata from all disks
  --OptaneMemory --enable    Create Optane Memory volume
  --OptaneMemory --disable   Separate Optane Memory into individual drives
  --OptaneMemory --progress  Display file cache migration progress
  --OptaneMemory --info      List Optane Memory settings
  --version (-V)             Display version information
  --fast-drive <id>          Specify cache/accelerator drive (NVMe M.2)
  --drive-to-accel <id>      Specify drive to accelerate (SATA/NVMe)

Return Codes:
  0 = Success
  1 = Request Failed
  2 = Invalid Request
  3 = Invalid Device
  4 = Request Unsupported
  5 = Device State Invalid

Requirements:
  - Windows 10 x64 RS5+
  - Intel RST driver 17.7.x+
  - RstCliPro version must match RST driver version
  - Administrator privileges required

License: Boost Software License v1.0 + Intel Software License Agreement
Copyright (C) Intel Corporation. All rights reserved.
