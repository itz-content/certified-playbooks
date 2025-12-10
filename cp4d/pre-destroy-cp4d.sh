#!/usr/bin/env bash

# Version 2.0 2024-02-14
# David Druker, IBM

# usage: delete-cp4d-user.sh $FQDN $TOKEN_TYPE $TOKEN $USERID

FQDN="${1}"; echo "FQDN = ${FQDN}"
TOKEN_TYPE="${2}"; echo "TOKEN_TYPE = ${TOKEN_TYPE}"
TOKEN="${3}"; echo "TOKEN = ${TOKEN}"
USERID="${4}"; echo "USERID = ${USERID}"

# set -x

echo -e "\nDeleting user $USERID in CP4D system $FQDN"

deleteStatus=$(curl -sS -k -X DELETE \
    --header 'Content-Type: application/json' \
    --header 'Accept: application/json' \
    --header "Authorization: $TOKEN_TYPE $TOKEN" \
    "https://${FQDN}/usermgmt/v1/user/${USERID}" \
    |  jq -r '._messageCode_')

if [[ $deleteStatus = success ]]; then
    echo -e "\nDeleted user $USERID in CP4D instance $FQDN.\n" | fmt
else
    echo -e "\nCould not delete $USERID. Data or programming error.\n" | fmt
    exit 72
fi
