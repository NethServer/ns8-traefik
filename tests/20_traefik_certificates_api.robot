*** Settings ***
Library    SSHLibrary
Resource          api.resource

*** Test Cases ***

Get default ACME server
    ${response} =  Run task    module/${MID}/get-acme-server    {}
    Should Be Equal As Strings    ${response['url']}        https://acme-v02.api.letsencrypt.org/directory


Set ACME server url to Let's Encrypt Staging
    ${response} =  Run task    module/${MID}/set-acme-server
    ...    {"url":"https://acme-staging-v02.api.letsencrypt.org/directory"}

Get configured ACME server
    ${response} =  Run task    module/${MID}/get-acme-server    {}
    Should Be Equal As Strings    ${response['url']}        https://acme-staging-v02.api.letsencrypt.org/directory

Request an invalid certificate with set-certificate
    ${response} =  Run task    module/${MID}/set-certificate
    ...    {"fqdn":"first.example.com"}    decode_json=${False}    rc_expected=3
    Should Contain    ${response}    newcert_acme_error

Get invalid certificate status obtained by set-certificate
    ${response} =  Run task    module/${MID}/get-certificate    {"fqdn": "first.example.com"}
    Should Be Equal As Strings    ${response['type']}    selfsigned

Request an invalid certificate with set-default-certificate
    ${response} =  Run task    module/${MID}/set-default-certificate
    ...    {"names": ["second.example.com"]}    decode_json=${False}    rc_expected=3
    Should Contain    ${response}    newcert_acme_error

Get invalid certificate status obtained by set-default-certificate
    ${response} =  Run task    module/${MID}/get-certificate    {"fqdn": "second.example.com"}
    Should Be Equal As Strings    ${response['type']}    selfsigned

Get certificate list
    ${response} =  Run task    module/${MID}/list-certificates    ""
    Should Be Empty    ${response['certificates']}

Delete invalid certificate
    ${response} =  Run task    module/${MID}/delete-certificate
    ...    {"serial": "UNKNOWN-EXAMPLE.COM","type":"internal"}    decode_json=${False}    rc_expected=2

Get empty certificates list
    ${response} =  Run task    module/${MID}/list-certificates    ""
    Should Be Empty    ${response['certificates']}

Reject a certificate without DNS names
    ${cert}    ${key} =    Generate a self-signed certificate    /O=YourOrganization/OU=YourUnit
    ${response} =  Run task    module/${MID}/upload-certificate
    ...    {"keyFile": "${key}", "certFile": "${cert}"}    rc_expected=5    decode_json=False
    Should Contain    ${response}    names_format

Generate a custom private and public key
    ${cert}    ${key} =    Generate a self-signed certificate    /CN=test.example.com    DNS:test.example.com
    Set Suite Variable    ${key}   ${key}
    Set Suite Variable    ${csr}   ${cert}

Upload rejected for a self-signed certificate
    ${response} =  Run task    module/${MID}/upload-certificate
    ...    {"keyFile": "${key}", "certFile": "${csr}"}    rc_expected=33

Upload a custom certificate
    # Disable strict certificate verification:
    Execute Command    runagent -m ${MID} python3 -c 'import agent ; agent.set_env("UPLOAD_CERTIFICATE_VERIFY_TYPE", "selfsign")'
    ${response} =  Run task    module/${MID}/upload-certificate
    ...    {"keyFile": "${key}", "certFile": "${csr}"}
    ${response} =  Run task    module/${MID}/get-certificate    {"fqdn": "test.example.com"}
    Should Be Equal As Strings    ${response['fqdn']}        test.example.com
    Should Be Equal As Strings    ${response['obtained']}    True
    Should Be Equal As Strings    ${response['type']}    custom
    # check if the certificate is stored in redis
    ${response} =    Execute Command    redis-cli --raw EXISTS module/${MID}/certificate/test.example.com
    Should Be Equal As Integers    ${response}    1
    ${response} =    Execute Command    redis-cli --raw HGET module/${MID}/certificate/test.example.com custom
    Should Be Equal As Strings    ${response}    true
    # check if the certificate stored is base64 encoded
    ${response} =    Execute Command    command=redis-cli HGET module/${MID}/certificate/test.example.com cert | base64 -d    return_stdout=False    return_rc=True
    Should Be Equal As Integers    ${response}    0
    ${response} =    Execute Command    command=redis-cli HGET module/${MID}/certificate/test.example.com key | base64 -d    return_stdout=False    return_rc=True
    Should Be Equal As Integers    ${response}    0

The uploaded certificate path has name and fingerprint
    ${certs} =    Get custom certificates
    Length Should Be    ${certs}    1
    Should Match Regexp    ${certs}[0][path]    ^custom_certificates/test\\.example\\.com_[0-9a-f]{12}\\.crt$
    Set Suite Variable    ${old_path}    ${certs}[0][path]

A renewed certificate replaces the old one
    ${cert}    ${key} =    Generate a self-signed certificate    /CN=test.example.com    DNS:test.example.com,DNS:www.example.com
    Run task    module/${MID}/upload-certificate    {"keyFile": "${key}", "certFile": "${cert}"}
    ${certs} =    Get custom certificates
    Length Should Be    ${certs}    1
    Should Not Be Equal    ${certs}[0][path]    ${old_path}

Upload a certificate without CN
    ${cert}    ${key} =    Generate a self-signed certificate    /O=YourOrganization    DNS:nocn.example.com
    Run task    module/${MID}/upload-certificate    {"keyFile": "${key}", "certFile": "${cert}"}
    ${response} =  Run task    module/${MID}/get-certificate    {"fqdn": "nocn.example.com"}
    Should Be Equal As Strings    ${response['obtained']}    True
    Should Be Equal As Strings    ${response['type']}    custom

A wildcard certificate replaces the covered certificates
    # example.com is not covered by *.example.com: this certificate is kept
    ${cert}    ${key} =    Generate a self-signed certificate    /CN=example.com    DNS:example.com,DNS:apex.example.com
    Run task    module/${MID}/upload-certificate    {"keyFile": "${key}", "certFile": "${cert}"}
    ${cert}    ${key} =    Generate a self-signed certificate    /O=YourOrganization    DNS:*.example.com
    Run task    module/${MID}/upload-certificate    {"keyFile": "${key}", "certFile": "${cert}"}
    ${certs} =    Get custom certificates
    ${paths} =    Evaluate    sorted(c['path'] for c in $certs)
    Length Should Be    ${paths}    2
    Should Match Regexp    ${paths}[0]    ^custom_certificates/example\\.com_[0-9a-f]{12}\\.crt$
    Should Match Regexp    ${paths}[1]    ^custom_certificates/wildcard\\.example\\.com_[0-9a-f]{12}\\.crt$
    ${response} =    Execute Command    redis-cli --raw EXISTS module/${MID}/certificate/test.example.com
    Should Be Equal As Integers    ${response}    0
    ${response} =  Run task    module/${MID}/get-certificate    {"fqdn": "test.example.com"}
    Should Be Equal As Strings    ${response['type']}    custom

Delete custom certificates
    ${certs} =    Get custom certificates
    FOR    ${cert}    IN    @{certs}
        Run task    module/${MID}/delete-certificate    {"path": "${cert}[path]","type":"custom"}
    END
    ${certs} =    Get custom certificates
    Should Be Empty    ${certs}
    ${response} =    Execute Command    redis-cli --raw EXISTS module/${MID}/certificate/example.com
    Should Be Equal As Integers    ${response}    0

Restore strict certificate verification
    Execute Command    runagent -m ${MID} python3 -c 'import agent ; agent.set_env("UPLOAD_CERTIFICATE_VERIFY_TYPE", "chain")'

*** Keywords ***
Generate a self-signed certificate
    [Arguments]    ${subj}    ${san}=${EMPTY}
    ${addext} =    Set Variable If    '${san}' != ''    -addext "subjectAltName=${san}"    ${EMPTY}
    ${plain_key} =    Execute Command    openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256
    ${plain_cert} =    Execute Command    echo "${plain_key}" \| openssl req -key /dev/stdin -x509 -sha256 -days 30 -nodes -subj "${subj}" ${addext}
    ${encoded_key} =    Execute Command    echo "${plain_key}" \| base64 -w 0
    ${encoded_cert} =    Execute Command    echo "${plain_cert}" \| base64 -w 0
    RETURN    ${encoded_cert}    ${encoded_key}

Get custom certificates
    ${response} =  Run task    module/${MID}/list-certificates    ""
    ${certs} =    Evaluate    [c for c in $response['certificates'] if c['type'] == 'custom']
    RETURN    ${certs}
