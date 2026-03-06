#!/usr/bin/env bash
# Google Workspace CLI - Usage Examples

echo "=== Drive ==="
gws drive files list --pageSize=10

echo ""
echo "=== Gmail (Inbox) ==="
gws gmail messages list --userId=me --labelIds=INBOX --maxResults=5

echo ""
echo "=== Calendar (upcoming events) ==="
gws calendar events list --calendarId=primary --maxResults=5 --orderBy=startTime --singleEvents=true

echo ""
echo "=== Authenticated accounts ==="
gws auth accounts
