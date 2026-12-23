#!/bin/bash

# Workaround for GitLab ENTRYPOINT double execution (issue: 1380)
[ -f /tmp/gitlab-runner.lock ] && exit || >/tmp/gitlab-runner.lock

# If we have a GOOGLE_APPLICATION_CREDENTIALS file defined - activate it
if [ ! -z "$GOOGLE_APPLICATION_CREDENTIALS" ]
then
    # If the variable isn't a file path, but the actual contents of the file - drop it into a temporary file
    if [ ! -f "$GOOGLE_APPLICATION_CREDENTIALS" ]
    then
        FILENAME=$(mktemp --suffix=.json)
        printenv GOOGLE_APPLICATION_CREDENTIALS > "$FILENAME"
        export GOOGLE_APPLICATION_CREDENTIALS="$FILENAME"
    fi
    # GitLab passes its ID token as a variable, but gcloud reads it from a file
    if [ ! -z "$GITLAB_OIDC_TOKEN" ]
    then
        (umask 077; printf '%s' "$GITLAB_OIDC_TOKEN" > /tmp/gitlab-oidc-token)
    fi

    # Accepts a service account key or a Workload Identity Federation config (keyless).
    # The login may not contact Google, so ask for a token to prove it works.
    gcloud auth login --quiet --cred-file="$GOOGLE_APPLICATION_CREDENTIALS" \
        && gcloud auth print-access-token > /dev/null \
        || { echo "GCP login failed" >&2; exit 1; }
    
    if [ ! -z "$CLOUDSDK_CONTAINER_CLUSTER" ]
    then
        gcloud container clusters get-credentials $CLOUDSDK_CONTAINER_CLUSTER
        docker-credential-gcr configure-docker
    fi
else
    echo "GCP Credentials not found"
fi

exec "$@"
