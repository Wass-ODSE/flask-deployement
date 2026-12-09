#!/bin/bash
# e2e_test.sh - end-to-end test van beide Flask-applicaties
# Gebruik: ./e2e_test.sh <intern-IP> [extern-IP]
#   ./e2e_test.sh 10.123.0.254 192.168.1.50
INTERNAL="${1:-localhost}"
EXTERNAL="${2:-}"
PASS=0; FAIL=0

check() {  # naam url verwachte-tekst
    if body=$(curl -fs --max-time 5 "$2") && grep -q "$3" <<< "$body"; then
        echo "PASS  $1  ($2)"; PASS=$((PASS+1))
    else
        echo "FAIL  $1  ($2)"; FAIL=$((FAIL+1))
    fi
}

login_test() {  # naam base-url
    jar=$(mktemp)
    curl -fs -c "$jar" -b "$jar" -L --max-time 5 -d "username=student&password=cisco123" "$2/login" | grep -q "Welkom, student" \
        && { echo "PASS  $1 login student/cisco123  ($2)"; PASS=$((PASS+1)); } \
        || { echo "FAIL  $1 login  ($2)"; FAIL=$((FAIL+1)); }
    curl -fs -L --max-time 5 -d "username=student&password=fout" "$2/login" | grep -q "Ongeldige" \
        && { echo "PASS  $1 fout wachtwoord geweigerd"; PASS=$((PASS+1)); } \
        || { echo "FAIL  $1 fout wachtwoord"; FAIL=$((FAIL+1)); }
    rm -f "$jar"
}

echo "--- Intern netwerk ($INTERNAL) ---"
check "flask_app       /"        "http://$INTERNAL:5050/"        "flask_app"
check "flask_app       /health"  "http://$INTERNAL:5050/health"  '"status":"ok"'
check "flask_app_login /login"   "http://$INTERNAL:5051/login"   "Inloggen"
check "flask_app_login /health"  "http://$INTERNAL:5051/health"  '"status":"ok"'
login_test "flask_app_login" "http://$INTERNAL:5051"

if [ -n "$EXTERNAL" ]; then
    echo "--- Extern netwerk via static PAT ($EXTERNAL) ---"
    check "flask_app       (50505)" "http://$EXTERNAL:50505/"       "flask_app"
    check "flask_app_login (50506)" "http://$EXTERNAL:50506/login"  "Inloggen"
    login_test "flask_app_login (extern)" "http://$EXTERNAL:50506"
fi

echo "--- Resultaat: $PASS geslaagd, $FAIL mislukt ---"
[ "$FAIL" -eq 0 ]
