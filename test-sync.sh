#!/bin/bash
echo "========================================"
echo "Skills Sync System Test Suite"
echo "========================================"
echo ""

# Test 1: Initial state
echo "Test 1: Check initial state"
echo "PAI skills:"
ls pai-skills/ 2>/dev/null | tr '\n' ' ' && echo ""
echo "Anthropic skills:"
ls anthropic-skills/ 2>/dev/null | grep -v "THIRD_PARTY\|README" | tr '\n' ' ' && echo ""
echo "✅ Test 1 passed"
echo ""

# Test 2: Disable one PAI skill
echo "Test 2: Disable Browser skill"
sed -i '' 's/^pai-browser-skill:Browser/# pai-browser-skill:Browser/' skills.conf
grep "browser-skill" skills.conf
echo ""

# Test 3: Enable one Anthropic skill  
echo "Test 3: Enable skill-creator from Anthropic"
sed -i '' 's/# skill-creator:skill-creator/skill-creator:skill-creator/' skills.conf
grep "skill-creator:skill-creator" skills.conf
echo ""

# Test 4: Run sync
echo "Test 4: Running sync..."
./sync-skills.sh
echo ""

# Test 5: Verify results
echo "Test 5: Verify changes"
echo "PAI skills (Browser should be gone):"
ls pai-skills/ 2>/dev/null | tr '\n' ' ' && echo ""
if [ ! -d "pai-skills/Browser" ]; then
    echo "✅ Browser removed successfully"
else
    echo "❌ Browser still exists"
fi
echo ""

echo "Anthropic skills (skill-creator should exist):"
ls anthropic-skills/ 2>/dev/null | grep -v "THIRD_PARTY\|README" | tr '\n' ' ' && echo ""
if [ -d "anthropic-skills/skill-creator" ]; then
    echo "✅ skill-creator added successfully"
else
    echo "❌ skill-creator not found"
fi
echo ""

# Test 6: Restore original state
echo "Test 6: Restore original configuration"
sed -i '' 's/# pai-browser-skill:Browser/pai-browser-skill:Browser/' skills.conf
sed -i '' 's/^skill-creator:skill-creator/# skill-creator:skill-creator/' skills.conf
./sync-skills.sh
echo ""

# Test 7: Final verification
echo "Test 7: Verify restoration"
if [ -d "pai-skills/Browser" ]; then
    echo "✅ Browser restored"
else
    echo "❌ Browser not restored"
fi

if [ ! -d "anthropic-skills/skill-creator" ]; then
    echo "✅ skill-creator removed"
else
    echo "❌ skill-creator still exists"
fi
echo ""

echo "========================================"
echo "All tests completed!"
echo "========================================"
