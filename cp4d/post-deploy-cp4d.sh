#!/usr/bin/env bash

#echo "Number of params: $#"
#echo Current directory: `pwd`


# add-cp4d-user.sh
#
# add (import) cp4d user from attached SCIM or LDAP source
#
# Version 3.3 2024-03-04
# David Druker, IBM


# usage: add_cp4d_user.sh $FQDN $TOKEN_TYPE $TOKEN $DISPLAY_NAME $USERID $ROLES

FQDN="${1}"; echo "FQDN = ${FQDN}"
TOKEN_TYPE="${2}"; echo "TOKEN_TYPE = ${TOKEN_TYPE}"
TOKEN="${3}"; echo "TOKEN = ${TOKEN}"
USERID="${4}"; echo "USERID = ${USERID}"
GROUP="${5}"; echo  "GROUP = ${GROUP}"
TECHZONETOKEN="${6}"; echo "TECHZONETOKEN = xxxx"


#-------------functions--------------
function createDisplayName() {
    userProfile=$(curl -sS \
        --header 'Content-Type: application/json' --header 'Accept: application/json' \
        --header "Authorization: Bearer $TECHZONETOKEN" \
        "https://auth.techzone.ibm.com/profile/${USERID}")

    firstName=$(printf "%s" $userProfile|jq -r '.preferredfirstname')
    lastName=$(printf "%s" $userProfile|jq -r '.preferredlastname')
    email=$(printf "%s" $userProfile|jq -r '.emailaddress')

    if [ "$firstName" == null ]; then
        firstName="";
    fi

    if [ "$lastName" == null ]; then
        lastName="$email";
    fi

    displayName="${firstName} ${lastName}"
    printf "%s" "$displayName"   
}

function addUser() {
    userAdded=$(curl -sS -k -X POST \
        --header 'Content-Type: application/json' --header 'Accept: application/json' \
        --header "Authorization: $TOKEN_TYPE $TOKEN" \
        "https://${FQDN}/usermgmt/v1/user" \
    -d "{
        \"displayName\":\"${DISPLAY_NAME}\",
        \"email\":\"${USERID}\",
        \"username\":\"${USERID}\",
        \"authenticator\":\"external\",
        \"misc\":{
            \"realm_name\":\"verify-registration\",
            \"extAttributes\": {}
        }
    }")
    echo "userAdded = $userAdded"
    added=$(echo  "$userAdded" |jq -r '._messageCode_')
    echo "added = $added"

    if [[ $added = email_exist ]]; then
        echo -e "\nUser $USERID already exists in CP4D instance $FQDN\n" | fmt
    else
        echo -e "\nAdded user $USERID to CP4D instance $FQDN\n" | fmt
    fi
}

function enableUser() {
    enabledUser=$(curl -sS -k -X PUT \
        --header 'Content-Type: application/json' --header 'Accept: application/json' \
        --header "Authorization: $TOKEN_TYPE $TOKEN" \
        "https://${FQDN}/usermgmt/v1/user/${USERID}" \
    -d "{
        \"username\":\"${USERID}\",
        \"current_account_status\":\"enabled\"
    }")
    
    echo "enabledUser = $enabledUser"
    enabled=$(echo "$enabledUser" |jq -r '._messageCode_')
    echo "enabled = $enabled"

    if [[ $enabled = success ]]; then
        printf '\n%s\n\n' "Enabled user $USERID in CP4D instance $FQDN"
    else
        printf '\n%s\n' "Could not enable $USERID. Data or programming error."
        exit 65
    fi
}


function addUserToGroup { 
    # getGroupID 
    GROUP_DATA=$(curl -sS -k -X GET \
        --header 'Content-Type: application/json' --header 'Accept: application/json' \
        --header "Authorization: $TOKEN_TYPE $TOKEN" \
        "https://${FQDN}/usermgmt/v2/groups")
        GROUP_ID=$(echo -n "$GROUP_DATA" | jq --arg jgroup "$GROUP" -r '.results[]|select(.name==$jgroup).group_id')
   
    # get userUID
    userUID=$(curl -sS -k -X GET \
        --header 'Content-Type: application/json' --header 'Accept: application/json' \
        --header "Authorization: $TOKEN_TYPE $TOKEN" \
        "https://${FQDN}/usermgmt/v1/user/${USERID}" \
        | jq -r '.uid' )
    
    # check if user already member of the group
    memberStatus=$(curl -sS -k -X GET \
        --header 'Content-Type: application/json' --header 'Accept: application/json' \
        --header "Authorization: $TOKEN_TYPE $TOKEN" \
        "https://${FQDN}/usermgmt/v2/groups/${GROUP_ID}/members" \
        | jq -r  '.results[].uid'|grep $userUID)

        if [[ $memberStatus = "$userUID" ]]; then
            echo -e "\nUser $USERID in CP4D instance $FQDN already a member of group $GROUP\n" |fmt
            return
        fi
            
    # add userUID to GROUP_ID
    groupAddStatus=$(curl -sS -k -X POST \
        --header 'Content-Type: application/json' --header 'Accept: application/json' \
        --header "Authorization: $TOKEN_TYPE $TOKEN" \
        "https://${FQDN}/usermgmt/v2/groups/${GROUP_ID}/members" \
    -d "{
        \"user_identifiers\": [ $userUID ]
    }" |  jq -r '._messageCode_')
    
    if [[ $groupAddStatus = success ]]; then
        echo -e "\nAdded user $USERID in CP4D instance $FQDN to group $GROUP\n" |fmt
    else 
        echo -e "\nUnable to add user $USERID in CP4D instance $FQDN to group $GROUP\n" |fmt
        exit 79
    fi
}


#-------------end functions--------------

userStatus=$(curl -sS -k -X GET \
    --header 'Content-Type: application/json' --header 'Accept: application/json' \
    --header "Authorization: $TOKEN_TYPE $TOKEN" \
    "https://${FQDN}/usermgmt/v1/user/${USERID}" \
    | jq -r '._messageCode_')

if [[ $userStatus = not_found ]]; then
    DISPLAY_NAME=$(createDisplayName)
    addUser
    addUserToGroup
else
    enableUser
    addUserToGroup
fi
