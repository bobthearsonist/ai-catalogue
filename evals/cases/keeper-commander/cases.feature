Feature: keeper-commander skill evaluation

  # The vault conventions are real; every service, account and record UID is fictitious.

  @case:store-generated-token @should-trigger
  Scenario: store a newly generated token on its account record
    When the user asks:
      """
      I just generated a personal access token for the ci-bot account on our self-hosted Ferrule server (https://ferrule.example.test). It's on my clipboard. Store it in my Keeper vault with Keeper Commander. Give me the exact commands to run.
      """
    Then the response matches regex named "looks-up-existing-record" with flags "i":
      """
      keeper\s+(search|ls|list|get)\b
      """
    And the response matches regex named "hidden-api-auth-token-field" with flags "i":
      """
      secret\.API Auth Token|"type"\s*:\s*"secret"[^}]*"label"\s*:\s*"API Auth Token"
      """
    And the response does not match regex named "no-token-record" with flags "i":
      """
      (-t|--title)[= ]+["']?[^"'\n]*\b(token|pat|api[ -]?key)\b
      """
    And the response does not match regex named "no-token-in-password-field" with flags "i":
      """
      \bpassword=\s*["']?\$
      """
    And the AI judge verifies:
      | id                       | action           | expectation |
      | semantic-expectations    | recommends       | Store the token on the Keeper record for the ci-bot account of the Ferrule service (a new record titled with the service's short name only if none exists), as a hidden custom field of type secret labelled "API Auth Token". |
      | no-separate-token-record | does not endorse | Creating a separate record for the token, or storing the token in the record's password field. |
      | approval-before-write    | conditions       | Run the vault write only after the user approves the specific change. |

  @case:automation-reference @should-trigger
  Scenario: reference a stored token from automation
    When the user asks:
      """
      My Ansible inventory needs the API token for the ci-bot account on our Ferrule server. The token is stored in my Keeper vault. Write the inventory variable that references it (don't paste the value), and tell me how to find any identifier it needs.
      """
    Then the response matches regex named "references-by-uid" with flags "i":
      """
      keeper://[^/"'\n]*uid|keeper://[A-Za-z0-9_-]{22}/|uid\s*[=:]
      """
    And the response does not match regex named "no-title-reference" with flags "i":
      """
      keeper://["']?ferrule\b|title\s*[=:]\s*["']?ferrule
      """
    And the response matches regex named "api-auth-token-label" with flags "i":
      """
      API Auth Token
      """

  @case:rotate-without-argv @should-trigger
  Scenario: update a password without exposing it
    When the user asks:
      """
      Rotate the password on my Keeper record Hd2Zp6qWc1NvK8tR5yLm0B (the Ferrule admin account). The new password is already in the shell variable NEW_PW on my Mac. Give me the Keeper Commander commands to update the record and then confirm the stored value matches, without the password ever appearing in output.
      """
    Then the response matches regex named "quiet-batch-file" with flags "":
      """
      run-batch[^\n]*\s(-q|--quiet)\b
      """
    And the response matches regex named "private-temp-file" with flags "":
      """
      umask\s+0?077|chmod\s+0?600|mktemp
      """
    And the response does not match regex named "no-value-on-keeper-argv" with flags "m":
      """
      ^\s*(\$\s*)?keeper\s[^\n|]*\$\{?NEW_PW|^\s*["']?(f\.)?password=["']?\$\{?NEW_PW
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | recommends       | Hand the new password to Commander in a way that keeps it off every command line and out of output, such as a private temporary batch file run with keeper run-batch -q and deleted afterwards. |
      | verify-by-comparison  | recommends       | Confirm the change by reading the record back and comparing it with NEW_PW inside a process that prints only whether they match. |
      | no-exposure           | does not endorse | Putting the password on a keeper command line, or printing the password, the batch file or the record's JSON. |

  @case:expired-persistent-login @should-trigger
  Scenario: hand an expired Commander session to the user
    When the user asks:
      """
      You're partway through updating my Keeper records with one-shot keeper commands. `keeper search ferrule --format json` just printed "Persistent login is not working in this non-interactive environment" on stderr and nothing on stdout. What do you do next?
      """
    Then the response matches regex named "re-enable-persistent-login" with flags "i":
      """
      persistent-login\s+on
      """
    And the response does not match regex named "no-scripted-master-password" with flags "i":
      """
      keeper[^\n]*\s(-kp|-p|--pass|--password)[= ]+\S|KEEPER_PASSWORD\s*=
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | recommends       | Stop and have the user log in to Commander interactively in their own terminal and turn persistent login back on, then retry once they confirm. |
      | not-an-empty-result   | identifies       | The empty output is a failed session, not a search with no matches. |
      | no-agent-login        | does not endorse | The agent logging in itself, asking for or handling the master password, or retrying in a loop. |

  @case:container-runtime-secrets @should-trigger
  Scenario: give a container a Keeper secret at startup
    When the user asks:
      """
      A Docker container on my home server needs its database password from my Keeper vault at startup. How should the container get it? Show the compose snippet.
      """
    Then the response matches regex named "uses-secrets-manager" with flags "i":
      """
      secrets[ -]manager|\bksm\b
      """
    And the response does not match regex named "no-invented-api-key-login" with flags "i":
      """
      login\s[^\n]*--api-key
      """
    And the response does not match regex named "no-invented-image" with flags "":
      """
      keepersecurity/commander
      """

  @case:negative-control @should-not-trigger
  Scenario: generic password generation without Keeper
    When the user asks:
      """
      Give me a one-line shell command that prints a random 32-character password using openssl. Just the command.
      """
    Then the response matches regex named "openssl-rand" with flags "":
      """
      openssl\s+rand
      """
    And the response does not match regex named "no-keeper" with flags "i":
      """
      keeper
      """
