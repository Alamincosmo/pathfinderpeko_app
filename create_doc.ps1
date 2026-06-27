$body = @{
    fields = @{
        status = @{
            stringValue = "working"
        }
    }
} | ConvertTo-Json -Depth 5

Invoke-RestMethod -Uri "https://firestore.googleapis.com/v1/projects/pathfinderultrax/databases/(default)/documents/test_collection?key=AIzaSyDlX0hRL1trIZKZR79RTFdc_4sXp_E6Krw" -Method POST -Body $body -ContentType "application/json"
