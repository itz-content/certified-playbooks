# Repository: certified-playbooks/instructlab

## Purpose

Provides a post deploy script for installing the Instructlab software.

## Description

The following inputs are required to be passed in using the `deployment_variables.json`:

* ilab_version

The previous V1 pattern used a hard coded username and password for the install that are
hard set in the Terraform pattern. For this iteration the generic deployment user and
password are used so that they will always be unique per deploy.

The hostname must be set to a FQDN and resolvable in DNS.

TCP ports 443, 80 should be open/permitted.
