# Decision memo: what should we build next?

## 1. Recommendation

**CHANGE**

The prototype demonstrates a useful claims-handling workflow, but it needs improvements before it can be used in the real company. Testing identified issues with bill amount verification, supervisor approval status and policy waiting-period visibility.

## 2. What works and what must change

**What works:**
- Claims are grouped by readiness and waiting time.
- Missing documents are clearly identified.
- Claims with incomplete documents cannot be approved or rejected.
- Claims up to Rs 1,00,000 can be approved or rejected by the handler.
- Claims above Rs 1,00,000 can be sent to the supervisor.

**What must change:**
- Verify claimed amounts against actual bill amounts and highlight mismatches.
- Do not imply a claim is approved while an amount mismatch remains unresolved.
- Display critical policy restrictions, including waiting periods, prominently on the decision screen.
- Ensure supervisor actions update the claim status correctly.

## 3. Who needs to answer what?

- **COO / Business Strategy:** Confirm whether the proposed reduction in claims handling time is a suitable business target.
- **Claims Operations Head:** Confirm the approval rules, supervisor workflow and handling of amount mismatches.
- **Senior Claims Handlers:** Test whether the screens are clear and whether important policy restrictions are easy to identify.
- **IT / Product Team:** Confirm how document verification, policy checks and status updates will work in the real system.

## 4. The outcome we are working towards

Reduce claims handling time from 193 minutes to approximately 140 minutes for claims without missing documents by the first pilot review, without reducing accuracy or bypassing required approvals.

This is a proposed target based on the Day 6 estimates, not a measured production result.

## 5. What the first real version must do

1. Show complete claims first, prioritising the oldest waiting claim.
2. Compare the claimed amount with the actual bill amount and highlight any mismatch.
3. Prevent approval when required documents are missing.
4. Send claims above Rs 1,00,000 to the supervisor for final approval.
5. Display critical policy restrictions and waiting periods before a handler makes a decision.
6. Maintain accurate claim statuses throughout the workflow.

## 6. What this prototype does not prove

- It uses made-up claim data, not real customer records.
- It does not connect to actual company systems or payment services.
- AI document extraction and verification are simulated.
- Supervisor approval is simulated.
- The estimated time savings have not been validated in a real claims operation.

**Final decision:** CHANGE the prototype based on the handler feedback before considering a real pilot.