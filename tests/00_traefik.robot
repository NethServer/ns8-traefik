*** Settings ***
Library    SSHLibrary

*** Test Cases ***
Check if traefik service is loaded correctly
    ${output}  ${rc} =    Execute Command    runagent -m ${MID} systemctl --user show --property=LoadState traefik
    ...    return_rc=True
    Should Be Equal As Integers    ${rc}  0
    Should Be Equal As Strings    ${output}    LoadState=loaded

Access log keeps a request path and suppresses credential-bearing fields
    ${probe} =    Evaluate    uuid.uuid4().hex    modules=uuid
    ${path} =    Set Variable    /ns8-log-check-${probe}
    ${rc} =    Execute Command
    ...    curl --silent --output /dev/null --max-time 10 -H "Authorization: Bearer auth-${probe}" -H "Cookie: session=cookie-${probe}" -H "Referer: https://example.invalid/ref-${probe}" "http://127.0.0.1${path}?code=code-${probe}&state=state-${probe}"
    ...    return_rc=True    return_stdout=False
    Should Be Equal As Integers    ${rc}    0
    Wait Until Keyword Succeeds    10s    1s    Verify redacted request    ${path}    ${probe}

*** Keywords ***
Verify redacted request
    [Arguments]    ${path}    ${probe}
    ${log} =    Execute Command    runagent -m ${MID} podman logs --since 1m traefik 2>&1 | grep -F -- '${path}'
    Should Contain    ${log}    ${path}
    FOR    ${field}    IN    auth    cookie    ref    code    state
        Should Not Contain    ${log}    ${field}-${probe}
    END
