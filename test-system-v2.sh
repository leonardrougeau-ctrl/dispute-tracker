#!/bin/bash

echo "========================================="
echo "Dispute & Fraud Status Tracker - Test Suite v2"
echo "========================================="
echo ""

API_URL="http://localhost:3001"
WEB_URL="http://localhost:8080"

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

PASSED=0
FAILED=0

# Test 1: API Server Health
echo -e "${YELLOW}Test 1: API Server Health${NC}"
if curl -s $API_URL/api/admin/stats | grep -q "total"; then
  echo -e "${GREEN}✓ PASSED${NC}"
  ((PASSED++))
else
  echo -e "${RED}✗ FAILED${NC}"
  ((FAILED++))
fi

# Test 2: Create small dispute (should auto-approve)
echo -e "\n${YELLOW}Test 2: Create $25 dispute (auto-approve)${NC}"
RESPONSE=$(curl -s -X POST $API_URL/api/complaints \
  -H "Content-Type: application/json" \
  -d '{"consumer_email":"test1@email.com","consumer_name":"Test1","dispute_type":"fraud","amount":"25","description":"Test"}')
if echo "$RESPONSE" | grep -q "auto_approved\":true"; then
  echo -e "${GREEN}✓ PASSED - Auto-approved${NC}"
  REF=$(echo "$RESPONSE" | grep -o '"reference_number":"[^"]*"' | cut -d'"' -f4)
  echo "  Reference: $REF"
  ((PASSED++))
else
  echo -e "${RED}✗ FAILED${NC}"
  echo "  Response: $RESPONSE"
  ((FAILED++))
fi

# Test 3: Track the dispute
echo -e "\n${YELLOW}Test 3: Track dispute by reference${NC}"
if [ -n "$REF" ]; then
  TRACK=$(curl -s "$API_URL/api/complaints/$REF")
  if echo "$TRACK" | grep -q "resolved"; then
    echo -e "${GREEN}✓ PASSED - Status: resolved${NC}"
    ((PASSED++))
  else
    echo -e "${RED}✗ FAILED${NC}"
    ((FAILED++))
  fi
else
  echo -e "${RED}✗ FAILED - No reference number${NC}"
  ((FAILED++))
fi

# Test 4: Create $150 dispute (needs review)
echo -e "\n${YELLOW}Test 4: Create $150 dispute (needs review)${NC}"
RESPONSE2=$(curl -s -X POST $API_URL/api/complaints \
  -H "Content-Type: application/json" \
  -d '{"consumer_email":"test2@email.com","consumer_name":"Test2","dispute_type":"fraud","amount":"150","description":"Test"}')
if echo "$RESPONSE2" | grep -q "auto_approved\":false"; then
  echo -e "${GREEN}✓ PASSED - Not auto-approved${NC}"
  ((PASSED++))
else
  echo -e "${RED}✗ FAILED${NC}"
  ((FAILED++))
fi

# Test 5: Admin view all complaints
echo -e "\n${YELLOW}Test 5: Admin view all complaints${NC}"
COUNT=$(curl -s $API_URL/api/admin/complaints | grep -o '"id"' | wc -l)
if [ $COUNT -ge 2 ]; then
  echo -e "${GREEN}✓ PASSED - Found $COUNT complaints${NC}"
  ((PASSED++))
else
  echo -e "${RED}✗ FAILED - Only $COUNT complaints${NC}"
  ((FAILED++))
fi

# Test 6: Admin update status
echo -e "\n${YELLOW}Test 6: Admin update status${NC}"
COMPLAINT_ID=$(curl -s $API_URL/api/admin/complaints | grep -o '"id":[0-9]*' | head -1 | cut -d':' -f2)
if [ -n "$COMPLAINT_ID" ]; then
  UPDATE=$(curl -s -X PUT $API_URL/api/admin/complaints/$COMPLAINT_ID/status \
    -H "Content-Type: application/json" \
    -d '{"status":"under_review"}')
  if echo "$UPDATE" | grep -q "success"; then
    echo -e "${GREEN}✓ PASSED - Status updated to under_review${NC}"
    ((PASSED++))
  else
    echo -e "${RED}✗ FAILED${NC}"
    ((FAILED++))
  fi
else
  echo -e "${RED}✗ FAILED - No complaint ID${NC}"
  ((FAILED++))
fi

# Test 7: Boundary test - $49 (approve)
echo -e "\n${YELLOW}Test 7: Boundary test - $49 (should approve)${NC}"
BOUNDARY=$(curl -s -X POST $API_URL/api/complaints \
  -H "Content-Type: application/json" \
  -d '{"consumer_email":"boundary@test.com","consumer_name":"Boundary","dispute_type":"other","amount":"49","description":"Test"}')
if echo "$BOUNDARY" | grep -q "auto_approved\":true"; then
  echo -e "${GREEN}✓ PASSED - $49 auto-approved${NC}"
  ((PASSED++))
else
  echo -e "${RED}✗ FAILED${NC}"
  ((FAILED++))
fi

# Test 8: Boundary test - $50 (review)
echo -e "\n${YELLOW}Test 8: Boundary test - $50 (should go to review)${NC}"
BOUNDARY2=$(curl -s -X POST $API_URL/api/complaints \
  -H "Content-Type: application/json" \
  -d '{"consumer_email":"boundary2@test.com","consumer_name":"Boundary2","dispute_type":"other","amount":"50","description":"Test"}')
if echo "$BOUNDARY2" | grep -q "auto_approved\":false"; then
  echo -e "${GREEN}✓ PASSED - $50 requires review${NC}"
  ((PASSED++))
else
  echo -e "${RED}✗ FAILED${NC}"
  ((FAILED++))
fi

# Test 9: Statistics
echo -e "\n${YELLOW}Test 9: Statistics endpoint${NC}"
STATS=$(curl -s $API_URL/api/admin/stats)
if echo "$STATS" | grep -q "total"; then
  echo -e "${GREEN}✓ PASSED - Stats: $STATS${NC}"
  ((PASSED++))
else
  echo -e "${RED}✗ FAILED${NC}"
  ((FAILED++))
fi

# Test 10: Web pages
echo -e "\n${YELLOW}Test 10: Web pages accessible${NC}"
if curl -s -o /dev/null -w "%{http_code}" $WEB_URL/customer-self-service.html | grep -q "200"; then
  echo -e "${GREEN}✓ PASSED - Customer page${NC}"
  ((PASSED++))
else
  echo -e "${RED}✗ FAILED - Customer page${NC}"
  ((FAILED++))
fi

if curl -s -o /dev/null -w "%{http_code}" $WEB_URL/admin-simple.html | grep -q "200"; then
  echo -e "${GREEN}✓ PASSED - Admin page${NC}"
  ((PASSED++))
else
  echo -e "${RED}✗ FAILED - Admin page${NC}"
  ((FAILED++))
fi

# Summary
echo ""
echo "========================================="
echo -e "${YELLOW}Results: $PASSED Passed, $FAILED Failed${NC}"
echo "========================================="

if [ $FAILED -eq 0 ]; then
  echo -e "${GREEN}✅ ALL TESTS PASSED! System is ready.${NC}"
else
  echo -e "${RED}❌ Some tests failed. Please check.${NC}"
fi
