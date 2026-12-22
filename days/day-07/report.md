# Day 7 field report: would a handler use it?

## 1. Summary for the COO

My recommendation is CHANGE. The prototype demonstrates a simple claims-handling workflow, but it needs improvements before it can be used in the real company. Testing showed that handlers can identify complete claims, review documents and make decisions using clear rules. The handler helped identify an incorrect bill amount and a supervisor button that initially failed to update the claim status. These issues were corrected and tested.

## 2. What we showed

- **Claims inbox:** Displays claims in separate groups, with ready claims prioritised by waiting time and incomplete claims showing their missing documents.
- **AI summary:** Displays the claim summary, missing documents, claimed amount, bill amount and customer documents. It highlights amount mismatches.
- **Decision:** Displays actions according to claim status, including document-related actions and supervisor approval for claims above Rs 1,00,000.

## 3. What the handler corrected
| What she said | The rule for the real version | Test case |
|---|---|---|
| The C-1204 bill amount is Rs 1,30,350, not Rs 1,45,000. | Always compare the claimed amount with the actual bill amount and highlight differences. | Open C-1204 and verify both amounts and the Rs 14,650 mismatch. |
| The supervisor button did not initially update the claim status. | Claims above Rs 1,00,000 must move to Awaiting supervisor when sent for approval. | Open C-1204, click the supervisor button and verify its status changes. |
| C-1210 is missing its repair estimate, so it cannot be approved. | Claims with incomplete documents must not show Approve or Reject actions. | Open C-1210 and verify only the two document-related actions appear. |
| C-1204 says Claim approved by Sunita even though the amount mismatch is unresolved. | An unresolved amount mismatch must not be treated as a final approval. | Open C-1204 and verify the system does not imply final approval while the mismatch remains unresolved. |
| C-1208 does not prominently show the two-year waiting period on the decision screen. | Critical policy restrictions must be displayed before the handler makes a decision. | Open C-1208 and verify the waiting-period warning is visible before approval or rejection. |
## 4. One wrong AI answer

Claim C-1204 showed Rs 1,45,000 as the bill amount in the original AI draft. However, the actual hospital bill showed a NET PAYABLE amount of Rs 1,30,350. The difference is Rs 14,650. The prototype was corrected to display the actual bill amount and highlight the mismatch. The real version must verify AI-extracted amounts against the original documents before a handler makes a decision.
During Sunita's roleplay, two further improvements were identified: C-1204 must not imply approval while its amount mismatch remains unresolved, and C-1208 must clearly display its two-year waiting-period warning on the decision screen. These are additional changes required for the real version.
## 5. The outcome statement

Reduce claims handling time from 193 minutes to approximately 140 minutes for claims without missing documents by the first pilot review, without reducing accuracy or bypassing required approvals.

## 6. How I used the AI coding tool

- **One thing it got wrong or left out, and how I found it:** It initially displayed the claimed amount of C-1204 as the bill amount. I compared the AI summary with the original hospital bill and identified the mismatch.
- **The change request that worked best, word for word:**

"Fix the C-1204 amount calculation. The claimed amount is Rs 1,45,000, but the actual NET PAYABLE in the attached bill is Rs 1,30,350. Display both amounts correctly side by side and highlight the Rs 14,650 difference as an amount mismatch. Do not change the original claims data. Preserve all other screens and functionality."

The prototype uses made-up claims and simulated actions. It is not connected to real customer records, company systems or payment services.
