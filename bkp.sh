#!/bin/bash

DATE=$(date +%F)
BACKUP_DIR="/home/ubuntu/backup/jenkins-$DATE"

# Stop Jenkins
sudo systemctl stop jenkins

# Backup Jenkins Home
mkdir -p $BACKUP_DIR
cp -r /var/lib/jenkins/* $BACKUP_DIR

# Start Jenkins
sudo systemctl start jenkins

# Optional: Compress backup
tar -czf /home/ubuntu/backup/jenkins-$DATE.tar.gz -C /home/ubuntu/backup jenkins-$DATE
rm -rf $BACKUP_DIR

