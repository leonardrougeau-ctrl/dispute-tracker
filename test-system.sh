#!/bin/bash

echo "========================================="
echo "Dispute & Fraud Status Tracker - Test Suite"
echo "========================================="
echo ""

API_URL="http://localhost:3001"
WEB_URL="http://localhost:8080"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print test results
print_result() {
  if [ $1 -eq 0 ]; then
    echo -e "${GREEN}✓ PASSED: $2${NC}"
  else
    echo -e "${RED}✗ FAILED: $2${NC}"
    FAILED_TESTS=$((FAILED_TESTS+1))
  fi
}

FAILED_TESTS=0

# Test 1: Check if API server is running
echo -e "${YELLOW}Test 1: API Server Health${NC}"
curl -s -o /dev/null -w "%{http_code}" $API_URL/api/admin/stats | grep -q "200"
print_result $? "API server is running"

# Test 2: Customer can submit a dispute ($45 - auto-approve)
echo -e "\n${YELLOW}Test 2: Customer submits dispute ($45 - should auto-approve)${NC}"
RESPONSE=$(curl -s -X POST $API_URL/api/complaints \
  -H "Content-Type: application/json" \
  -d '{"consumer_email":"test_customer@email.com","consumer_name":"Test Customer","dispute_type":"billing_error","amount":"45","description":"Wrong charge on account"}')
echo "$RESPONSE" | grep -q "auto_approved\":true"
print_result $? "Auto-approval for $45 dispute"

# Extract reference number
REF_NUM=$(echo $RESPONSE | grep -o '"reference_number":"[^"]*"' | cut -d'"' -f4)
echo "   Reference number: $REF_NUM"

# Test 3: Customer can track dispute status
echo -e "\n${YELLOW}Test 3: Customer tracks dispute status${NC}"
curl -s "$API_URL/api/complaints/$REF_NUM" | grep -q "status\":\"resolved"
print_result $? "Tracking returns correct status"

# Test 4: Customer submits a dispute ($150 - needs review)
echo -e "\n${YELLOW}Test 4: Customer submits dispute ($150 - needs review)${NC}"
RESPONSE2=$(curl -s -X POST $API_URL/api/complaints \
  -H "Content-Type: application/json" \
  -d '{"consumer_email":"test2@email.com","consumer_name":"Test Customer 2","dispute_type":"fraud","amount":"150","description":"Unauthorized transaction"}')
echo "$RESPONSE2" | grep -q "auto_approved\":false"
print_result $? "Correctly identifies $150 needs review"

REF_NUM2=$(echo $RESPONSE2 | grep -o '"reference_number":"[^"]*"' | cut -d'"' -f4)
echo "   Reference number: $REF_NUM2"

# Test 5: Admin can view all complaints
echo -e "\n${YELLOW}Test 5: Admin views all complaints${NC}"
COMPLAINTS_COUNT=$(curl -s $API_URL/api/admin/complaints | grep -o '"id"' | wc -l)
if [ $COMPLAINTS_COUNT -ge 2 ]; then
  print_result 0 "Admin dashboard shows $COMPLAINTS_COUNT complaints"
else
  print_result 1 "Admin dashboard shows complaints"
fi

# Test 6: Admin can update status
echo -e "\n${YELLOW}Test 6: Admin updates dispute status${NC}"
# Get the ID of the first complaint
COMPLAINT_ID=$(curl -s $API_URL/api/admin/complaints | grep -o '"id":[0-9]*' | head -1 | cut -d':' -f2)
if [ -n "$COMPLAINT_ID" ]; then
  UPDATE_RESPONSE=$(curl -s -X PUT $API_URL/api/admin/complaints/$COMPLAINT_ID/status \
    -H "Content-Type: application/json" \
    -d '{"status":"under_review"}')
  echo "$UPDATE_RESPONSE" | grep -q "success\":true"
  print_result $? "Status update to 'under_review'"
  
  # Verify update
  curl -s "$API_URL/api/admin/complaints" | grep -q "under_review"
  print_result $? "Status change persists in database"
else
  print_result 1 "Could not find complaint ID"
fi

# Test 7: Auto-approval threshold test ($49)
echo -e "\n${YELLOW}Test 7: Boundary test - $49 (should approve)${NC}"
curl -s -X POST $API_URL/api/complaints \
  -H "Content-Type: application/json" \
  -d '{"consumer_email":"boundary@test.com","consumer_name":"Boundary Test","dispute_type":"other","amount":"49","description":"Boundary test"}' | grep -q "auto_approved\":true"
print_result $? "$49 dispute auto-approved"

# Test 8: Auto-approval threshold test ($50 - exact limit)
echo -e "\n${YELLOW}Test 8: Boundary test - $50 (should NOT auto-approve)${NC}"
curl -s -X POST $API_URL/api/complaints \
  -H "Content-Type: application/json" \
  -d '{"consumer_email":"boundary2@test.com","consumer_name":"Boundary Test 2","dispute_type":"other","amount":"50","description":"Boundary test"}' | grep -q "auto_approved\":false"
print_result $? "$50 dispute correctly goes to review"

# Test 9: Stats endpoint
echo -e "\n${YELLOW}Test 9: Statistics endpoint${NC}"
STATS=$(curl -s $API_URL/api/admin/stats)
echo "$STATS" | grep -q "total"
print_result $? "Stats endpoint returns data"

# Display stats
echo "   Stats: $STATS"

# Test 10: Web pages are accessible
echo -e "\n${YELLOW}Test 10: Web interface accessibility${NC}"
curl -s -o /dev/null -w "%{http_code}" $WEB_URL/customer-self-service.html | grep -q "200"
print_result $? "Customer self-service page loads"

curl -s -o /dev/null -w "%{http_code}" $WEB_URL/admin-simple.html | grep -q "200"
print_result $? "Admin dashboard page loads"

curl -s -o /dev/null -w "%{http_code}" $WEB_URL/login.html | grep -q "200"
print_result $? "Login page loads"

# Test 11: CSR can login (simulated)
echo -e "\n${YELLOW}Test 11: CSR authentication${NC}"
LOGIN_RESPONSE=$(curl -s -X POST $API_URL/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"csr@bank.com","password":"password123"}')
echo "$LOGIN_RESPONSE" | grep -q "success\":true"
print_result $? "CSR login successful"

# Test 12: CSR can file dispute on behalf of customer
echo -e "\n${YELLOW}Test 12: CSR files dispute for customer${NC}"
CSR_RESPONSE=$(curl -s -X POST $API_URL/api/complaints/csr \
  -H "Content-Type: application/json" \
  -d '{"consumer_name":"Phone Customer","consumer_email":"phone@customer.com","consumer_phone":"555-1234","dispute_type":"fraud","amount":"300","description":"CSR filed over phone","created_by_csr_id":1}')
echo "$CSR_RESPONSE" | grep -q "reference_number"
print_result $? "CSR can file dispute on behalf of customer"

# Summary
echo ""
echo "========================================="
if [ $FAILED_TESTS -eq 0 ]; then
  echo -e "${GREEN}✅ ALL TESTS PASSED!${NC}"
  echo "   System is fully functional"
else
  echo -e "${RED}❌ $FAILED_TESTS tests failed${NC}"
fi
echo "========================================="
