# Business logic and payments (BL1-BL5)

Applies when the app handles something of value: orders, payments, balances, credits, stock, coupons, trials, bookings, approvals. Sources: OWASP Business Logic Security and Third-Party Payment Gateway Integration Cheat Sheets.

These bugs pass every technical check: the input is well formed and the user is logged in, but the rule of the business is broken. Scanners often miss them, so first write down the rules in plain words ("a coupon works once per user", "a balance never goes below zero", "nobody approves their own request"). Then find the server code that enforces each one. If the answer is "the UI" or "nobody would do that", it is a finding.

## BL1 Amounts and quantities

- The client sends only product ids, quantities and a coupon code. The server reads the price from the database and computes the discount, shipping, tax and total. Look for `price`, `total`, `amount`, `discount` or `currency` read from the request.
- Quantities and amounts have a lower **and** an upper limit on the server. `-1`, `0`, `0.001` and `999999999` are all valid numbers: a negative quantity can lower the total, and a negative transfer can move money the wrong way.
- The final total is checked too, after all discounts: never below zero, and coupons do not stack unless that is intended.
- Money is stored as integers in the smallest unit (cents, kuruş) or as a decimal type, never as a float.

## BL2 Payment confirmation

The browser says nothing trustworthy about a payment. Look for an order marked as paid, or a plan upgraded, by a client call (`/api/orders/:id/complete`), by opening the success page, or from a value in the return URL.

**Fix:** mark as paid only after a signed webhook (OP3) or after the server asks the provider's API. In both cases compare:
- the status: with some payment methods the checkout finishes before the money arrives (Stripe: check `payment_status`)
- the amount and currency, against the order in your database
- the order id and its owner, so one successful payment cannot unlock a second order

The success page only displays the state. Notifications can arrive late or out of order: check the current state with the provider instead of ignoring them. Refunds, disputes and failed renewals also have to change what the user can access.

## BL3 One-time and limited things

Coupons, trials, gift cards, votes, invitations, stock, seats, credits and balances. "Check, then act" in two steps lets two parallel requests both pass the check.

Search: a `find`/`select` followed by an `update`/`insert` on the same record, such as `if (!coupon.used)`, `if (user.credits > 0)`, `if (product.stock >= qty)`.

**Fix:** let the database decide in one step.

```sql
-- Balance or stock: 0 changed rows means "not enough", so refuse. $1 must be positive (BL1).
update accounts set balance = balance - $1 where id = $2 and balance >= $1;

-- Once per user: the database rejects the second insert.
create unique index on coupon_redemptions (coupon_id, user_id);
```

When several rows must agree, use one transaction with a row lock (`select ... for update`). For calls that cannot be repeated safely, such as charging a card, send the provider's idempotency key and reuse the same key on a retry.

## BL4 Order of steps

Multi-step flows (signup, checkout, identity check, approval) can be called in any order by sending requests directly.

- The current step is stored on the server, and each endpoint checks it before acting. A step number in a hidden field, `localStorage` or an unsigned cookie is not a check.
- A finished step cannot run again, and a half-finished flow expires.
- Actions depend on the record's state as well as its owner: no cancelling after shipping, no editing after approval, no approving your own request.
- The same rule holds on every way in: web route, mobile API, old API version, admin tool, webhook.

## BL5 Giveaways and abuse

Free trials, signup credits, referral rewards and promo codes attract people who open many accounts.

- Each has its own rate limit and a cap: per action, per account and in total.
- Trial and bonus eligibility depends on more than an email address, for example a verified phone number or the payment method. `name+1@example.com` is a new address but not a new person.
- Referrals do not pay when both accounts are clearly the same person.
- Every credit, bonus and redemption is logged with the user, the amount and the time (OP5).

Report what the abuse costs. A free trial of a cheap feature is Low; signup credits that pay for AI calls or can be cashed out are High.
