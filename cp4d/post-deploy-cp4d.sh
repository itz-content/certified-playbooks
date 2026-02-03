#!/usr/bin/env bash

#echo "Number of params: $#"
#echo Current directory: `pwd`


# add-cp4d-user.sh
#
# add (import) cp4d user from attached SCIM or LDAP source
#
# Version 4.0 2024-03-04
# David Druker, IBM
# Ben Foulkes, IBM

echo Variables from reservation:
cat ./post_deploy_variables.json

post_deploy_variables="post_deploy_variables.json"
FQDN=$(jq -r '.variables.fqdn' "$post_deploy_variables")
TOKEN_TYPE=$(jq -r '.variables.token_type' "$post_deploy_variables")
TOKEN=$(jq -r '.variables.token' "$post_deploy_variables")
USERID=$(jq -r '.deployment.requester_id' "$post_deploy_variables")
GROUP=$(jq -r '.variables.group' "$post_deploy_variables")
TECHZONETOKEN=$(jq -r '.variables.techzonetoken' "$post_deploy_variables")

echo Requestor: ${requester_id}

echo  ${tzvmssh}  
echo ${tz_vm_ip}
echo ${tz_vm_ssh_port}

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

cat > ./post_deploy_text_output.txt <<EOF
<style> .additionalInstructions { font-family: Arial, sans-serif; margin: 20px; } .additionalInstructions h4 { font-size: 1.2em; font-weight: normal; background-color: #002d9c; border: 1px solid #b6dfc5; padding: 10px; border-radius: 5px; color: #dde1e6; } .additionalInstructions .bold { font-weight: bold; color: #ffffff; } .additionalInstructions table { width: 100%; border-collapse: collapse; margin-top: 15px; } .additionalInstructions td { border: 1px solid #cce3d0; padding: 12px; font-size: 0.95em; background-color: #d0e2ff; } .additionalInstructions tr:nth-child(even) td { background-color: #f1f9f4; } </style> <div class="additionalInstructions" id="additionalInstructions"> <h4><span class="bold">**Techzone CP4D Model Home access results**"</span></h4> <table> <tbody><tr><td colspan="100%"><div> <h2>Instance URL</h2> <ul> <li>${access_url}</li> </ul></td></tr> <tr><td colspan="100%"><div> <h2>Status</h2> <ul> <li>${userStatus}</td></tr><tr><td colspan="100%"><div>  </ul></td></tr></tbody></table> </div>
EOF
