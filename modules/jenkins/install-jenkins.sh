#!/bin/bash

# Update packages
dnf update -y

# Install Java, Git and Docker
dnf install -y java-21-amazon-corretto wget git docker

# Add Jenkins repository
wget -O /etc/yum.repos.d/jenkins.repo \
https://pkg.jenkins.io/rpm-stable/jenkins.repo

# Import Jenkins key
rpm --import https://pkg.jenkins.io/rpm-stable/jenkins.io-2023.key

# Install Jenkins
dnf install -y jenkins

# Start Docker
systemctl enable docker
systemctl start docker

# Allow Jenkins to use Docker
usermod -aG docker jenkins

# Start Jenkins
systemctl enable jenkins
systemctl start jenkins