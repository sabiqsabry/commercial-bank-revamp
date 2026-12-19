"""The phone workflows. Every caption says only what the footage under it shows."""
from ev import at, p, h
from shots import PhoneShot, Compare

FACE = "Face ID is simulated in this prototype"

def pay_bill():
    c = "I02-pay-bill"
    tap, review = at(c, "Electricity bill"), at(c, "Review")
    face, paid = at(c, "Confirm with Face ID"), at(c, "Receipt")
    confirm = at(c, "Confirm payment")
    return PhoneShot(
        c, [h(3.7, 0.9), p(3.7, 6.2, 1.2), p(6.2, 8.3, 1.25), p(8.3, 10.0, 3.0), p(10.0, 11.45, 1.0), h(11.45, 1.9),
            p(11.45, 14.0, 1.25), p(14.0, 17.0, 1.0), h(17.0, 0.6)],
        chapter=1, kick="Paying a bill",
        caps=[(None, ["The bill that is due", "is already on Home."], None),
              (8.45, ["Total, fee and date,", "before you pay."], FACE),
              (paid + .1, ["Paid, with a receipt", "to keep or share."], None)],
        path=(["Home", "Coming up", "Review", "Face ID", "Receipt"],
              [(None, 0), (tap - .5, 1), (8.3, 2), (face - .2, 3), (paid, 4)]),
        calls=[(11.3, confirm + .15, (40, 912, 1166, 1380), "Fee and total"),
               (paid + .7, ("u", -.05), (50, 580, 1156, 1140), "Paid")],
        cam=[(tap - .1, "near"), (face, "near")],
        chimes=[(paid + .15, "success")])

def paid_compare():
    c = "I02-pay-bill"
    return Compare(
        [(c, 1.0, 1.6, "Before"), (c, 21.0, 24.0, "After")], chapter=1, kick="Paying a bill",
        lines=["Home shows", "the new balance."], dur=3.75, name="balance before and after",
        calls=[((50, 420, 1155, 950), "Before the bill"), ((50, 420, 1155, 950), "After")])

def not_enough():
    c = "I05a-not-enough"
    send, amount, done = at(c, "Send"), at(c, "Amount"), at(c, "Done")
    result = at(c, "Not enough")
    return PhoneShot(
        c, [p(0.3, 1.5, 1.0), p(2.0, 4.4, 1.9), p(4.7, 8.5, 1.9), p(8.5, 9.9, 1.0), p(9.9, 12.6, 1.0)],
        calls=[(result + .2, ("u", -.05), (40, 1180, 1170, 1640), "Not enough money")],
        chapter=1, kick="A safety check", side="L",
        caps=[(None, ["Not enough money?", "Caught on the form."], "Continue stays off until the amount fits", (result + .2, None))],
        path=(["Home", "Send money", "Payee", "Amount"],
              [(None, 0), (send + .3, 1), (at(c, "To") - .1, 2), (amount - .1, 3)]),
        cam=[(at(c, "To"), "mid", .45), (amount + .8, "near", .68), (result + .3, "close", .34, .9)],
        chimes=[(result, "stop")])

def unknown_result():
    c = "I05b-unknown-result"
    confirm, face = at(c, "Confirm payment"), at(c, "Confirm with Face ID")
    result, history = at(c, "We can't"), at(c, "Open transaction history")
    return PhoneShot(
        c, [h(9.0, 1.4), p(9.0, 10.6, 1.3), p(10.6, 12.3, 1.2), p(12.3, 15.4, 1.0), p(15.4, 18.6, 1.25)],
        calls=[(result + .5, history - .05, (40, 625, 1166, 1045), "What it says")],
        chapter=1, kick="When the bank does not answer", side="R",
        caps=[(None, ["If the bank", "does not answer?"], None),
              (result + .35, ["It says plainly:", "do not send it again."], "One tap to check the history first")],
        path=(["Review", "Face ID", "Unclear result", "History"],
              [(None, 0), (face - .2, 1), (result, 2), (history + .4, 3)]),
        cam=[(confirm - .2, "mid", .62, .8), (face, "mid", .48, .7), (result + .6, "near", .30, .8),
             (history - .1, "near", .47, .6), (history + 1.6, "mid", .45, .9)],
        chimes=[(result + .1, "stop")])

def freeze_limit():
    c = "I06a-card-freeze-limit"
    freeze, frozen = at(c, "Freeze"), at(c, "Card frozen")
    unfreeze, limits = at(c, "Unfreeze"), at(c, "Limits")
    drag, save, saved = at(c, "Lower daily"), at(c, "Save limit"), at(c, "Daily limit saved")
    return PhoneShot(
        c, [p(0.9, 2.4, 1.2), p(2.6, 5.4, 1.15), p(5.9, 8.4, 1.4), p(9.4, 11.4, 1.6), p(11.4, 13.6, 1.15),
            p(13.6, 17.0, 1.3)],
        calls=[(frozen + .35, unfreeze - .1, (80, 390, 1130, 1050), "Card frozen"),
               (saved + .3, ("u", -.05), (40, 1720, 1170, 2290), "Limit saved")],
        chapter=2, kick="Cards",
        caps=[(None, ["Freeze a card,", "and unfreeze it."], None),
              (limits - .2, ["Set your own", "daily limit."], "Drag, then save")],
        path=(["Cards", "Freeze", "Limits", "Saved"],
              [(None, 0), (freeze - .3, 1), (limits - .3, 2), (saved, 3)]),
        cam=[(freeze - .1, "near", .42, .9), (frozen + .9, "near", .34, .9), (unfreeze - .1, "near", .52, .7),
             (limits - .1, "near", .58, .6), (drag + .2, "near", .74, .8), (saved + .4, "mid", .62, .9)],
        chimes=[(frozen, "freeze"), (saved, "success")])

def pay_card():
    c = "I06b-pay-card"
    cc, pay = at(c, "Credit card"), at(c, "Pay this card")
    mini, confirm = at(c, "Minimum"), at(c, "Confirm payment")
    face, done = at(c, "Confirm with Face ID"), at(c, "Receipt")
    return PhoneShot(
        c, [p(2.8, 4.2, 1.2), p(6.2, 7.6, 1.3), p(8.4, 10.3, 1.35), p(13.0, 14.0, 1.2), p(14.8, 18.0, 1.25), h(18.0, 0.6)],
        calls=[
               (done + .7, ("u", -.05), (40, 580, 1170, 1140), "Card paid")],
        chapter=2, kick="Paying the credit card", side="C",
        caps=[(None, ["Pay the card:", "minimum or full."], FACE)],
        path=(["Cards", "Credit card", "Amount", "Face ID", "Receipt"],
              [(None, 0), (cc + .2, 1), (mini - .4, 2), (face - .2, 3), (done, 4)]),
        cam=[(cc + .7, "mid", .36, .8), (pay - .1, "near", .66, .8), (mini + .6, "near", .40, .7),
             (confirm - .1, "mid", .66, .6), (done + .8, "near", .32, .8)],
        chimes=[(done + .1, "success")])

def insights():
    c = "I08a-insights"
    tap, prev = at(c, "Insights"), at(c, "Previous month")
    result = at(c, "Previous month by")
    return PhoneShot(
        c, [p(1.0, 3.3, 1.4), p(4.5, 6.0, 1.2), p(6.4, 8.4, 1.2), p(8.7, 14.0, 1.9)],
        calls=[(result + .2, 8.7, (45, 850, 1165, 1450), "Last month")],
        chapter=4, kick="Where the money goes",
        caps=[(None, ["Spending, sorted", "month by month."], "Money in, money out and categories", (result + .2, None))],
        path=(["Home", "Plan ahead", "Insights", "Last month"],
              [(None, 0), (tap - .6, 1), (tap + .4, 2), (prev + .1, 3)]),
        cam=[(tap - .1, "near", .54, .9), (prev - .2, "mid", .34, .8), (result + .2, "near", .38, .8),
             (result + 2.4, "near", .62, 1.0), (14.0, "mid", .6, .9)])

def open_fd():
    c = "I08b-open-fd"
    openfd, six = at(c, "Open a fixed deposit"), at(c, "6 months")
    twelve, review = at(c, "12 months"), at(c, "Review deposit")
    confirm, opened = at(c, "Open deposit"), at(c, "Deposit opened")
    return PhoneShot(
        c, [p(4.6, 6.0, 1.1), p(7.0, 8.0, 1.0), p(9.2, 10.6, 1.2), p(11.8, 14.2, 1.15), p(15.4, 16.6, 1.1),
            p(18.0, 21.4, 1.3)],
        calls=[
               (at(c, "Maturity preview, 12") + .15, 15.3, (45, 1440, 1165, 2090), "12 months"),
               (opened + .5, ("u", -.05), (45, 960, 1165, 1640), "Opened")],
        chapter=4, kick="Saving", side="L",
        caps=[(None, ["See what a deposit", "pays, then open it."], "Sample rates, not the bank's published rates")],
        path=(["Deposits", "Term", "Review", "Opened"],
              [(None, 0), (openfd + .3, 1), (review - .2, 2), (19.1, 3)]),
        cam=[(openfd - .1, "mid", .70, .8), (9.9, "near", .58, .8), (twelve - .1, "near", .55, .6),
             (review - .1, "mid", .72, .6), (confirm - .1, "near", .72, .7), (opened + .9, "near", .38, .9)],
        chimes=[(opened + .2, "success")])

def loan():
    c = "I08c-loan-schedule"
    loans, personal, sched = at(c, "Loans"), at(c, "Personal loan"), at(c, "Repayment schedule")
    return PhoneShot(
        c, [p(4.0, 5.2, 1.0), p(5.7, 6.9, 1.0), p(8.3, 9.6, 1.0), p(9.6, 12.6, 1.2)],
        calls=[(sched + .5, ("u", -.05), (45, 745, 1165, 1480), "Payments to come")],
        chapter=4, kick="Borrowing",
        caps=[(None, ["The loan, and every", "payment still to come."], "Estimated from the current balance and rate", (sched + .4, None))],
        path=(["Deposits and loans", "Loans", "Personal loan", "Schedule"],
              [(None, 0), (loans, 1), (personal, 2), (sched, 3)]),
        cam=[(loans - .1, "mid", .28, .8), (personal + .1, "mid", .34, .5), (8.9, "near", .30, .7),
             (sched + 1.0, "near", .60, 1.1)])

def notifications():
    c = "I09b-notifications"
    bell, alert, review = at(c, "Bell"), at(c, "New sign-in"), at(c, "Review your devices")
    return PhoneShot(
        c, [p(0.4, 2.0, 1.1), p(2.9, 4.2, 1.1), p(5.2, 9.0, 1.25)],
        calls=[],
        chapter=5, kick="Alerts", dark=1.0,
        caps=[(None, ["A new sign-in?", "Check your devices."], None)],
        path=(["Home", "Notifications", "Sign-in alert", "Devices"],
              [(None, 0), (bell + .3, 1), (alert + .3, 2), (review + .5, 3)]),
        cam=[(bell - .1, "near", .14, .8), (alert - .1, "mid", .36, .7), (review - .1, "near", .76, .9),
             (review + 2.0, "mid", .42, 1.0)])

def find_payment():
    c = "I03-find-payment"
    account, search, typed = at(c, "Everyday Savings"), at(c, "Search transactions"), at(c, "keells")
    result, txn = at(c, "Search results"), at(c, "Keells transaction")
    receipt = at(c, "Transaction receipt")
    return PhoneShot(
        c, [h(0.4, 0.75), p(0.4, 2.6, 1.25), p(4.4, 7.9, 1.45), p(8.5, 11.0, 1.4), p(11.5, 12.0, 1.0), p(12.4, 13.2, 0.5)],
        chapter=1, kick="Finding a payment", side="L",
        caps=[(None, ["Search by name", "as you type."], None),
              (txn - .4, ["Open it for", "the full receipt."], None)],
        path=(["Home", "Account", "Search", "Receipt"],
              [(None, 0), (account + .3, 1), (search - .2, 2), (receipt - .5, 3)]),
        calls=[(receipt + .2, ("u", -.05), (45, 1080, 1165, 1600), "The receipt")],
        cam=[(search - .2, "near")])

def security():
    c = "I09c-security"
    more, sec = at(c, "More tab"), at(c, "Security")
    remove, confirm, removed = at(c, "Remove Chrome"), at(c, "Remove device"), at(c, "Device removed")
    limits, other, daily = at(c, "Transaction limits"), at(c, "To other banks"), at(c, "Daily limit")
    done, save, saved = at(c, "Done"), at(c, "Save limit"), at(c, "Lower limit saved")
    return PhoneShot(
        c, [h(0.9, 0.4), p(0.9, 3.2, 1.5), p(4.2, 5.6, 1.2), p(6.3, 8.6, 1.3), p(9.5, 11.0, 1.4), p(11.6, 14.4, 1.7),
            p(14.4, 19.4, 3.2), p(19.4, 20.2, 1.0), p(21.2, 23.8, 1.25)],
        calls=[
               (removed + .25, removed + 2.0, (40, 1500, 1170, 2290), "Removed"),
               (saved + .3, ("u", -.05), (40, 1440, 1170, 2300), "Limit saved")],
        chapter=5, kick="Staying in control", dark=1.0, side="C",
        caps=[(None, ["Lost a laptop?", "Remove the device."], None),
              (limits + .3, ["Lower a daily limit", "yourself."], "Sample limits")],
        path=(["More", "Security", "Your devices", "Limits", "Saved"],
              [(None, 0), (sec - .1, 1), (remove - .3, 2), (limits - .2, 3), (saved, 4)]),
        cam=[(sec - .1, "mid", .70, .6), (remove - .2, "near", .70, .7), (confirm - .1, "near", .76, .4),
             (removed + .7, "near", .52, .7), (other - .1, "mid", .52, .8), (daily + .6, "near", .68, .8),
             (19.9, "near", .34, .7), (save - .1, "near", .76, .6), (saved + 1.0, "mid", .62, .8)],
        chimes=[(removed, "success"), (saved, "success")])

def larger_text():
    c = "I09d-large-text-simple"
    big = at(c, "Larger text &")
    return PhoneShot(
        c, [p(3.7, 4.8, 1.0), p(5.7, 8.3, 0.9)],
        chapter=5, kick="Easier to read", dark=1.0,
        caps=[(None, ["Larger text and", "a simpler Home."], "One switch, for anyone who wants it")],
        path=(["More", "Appearance", "Simple view"], [(None, 1), (big - .1, 2)]),
        cam=[(big - .1, "near")])

def simple_compare():
    c = "I09d-large-text-simple"
    return Compare(
        [("I09a-theme-switch", 13.4, 13.4, "Standard Home"), (c, 12.6, 14.0, "Simple Home")], chapter=5,
        kick="Easier to read", dark=1.0, lines=["Bigger buttons,", "fewer things."], dur=3.7, name="simple view compare")

def signin_home():
    c = "I01-signin-home"
    use, face, home = at(c, "Use Face ID"), at(c, "Sign in with Face ID"), at(c, "Home")
    hide, show = at(c, "Hide balances"), at(c, "Show balances")
    due = at(c, "Bill due")
    return PhoneShot(
        c, [h(1.1, 0.7), p(1.1, 3.2, 1.2), p(3.8, 5.9, 1.15), p(7.0, 8.7, 1.1), h(8.7, 2.45), p(9.3, 10.6, 1.15), p(11.4, 14.4, 1.3)],
        calls=[
               (8.68, show - .04, (50, 420, 1155, 950), "Balances hidden")],
        chapter=0, kick="Morning",
        caps=[(None, ["Good morning.", "Sign in with a look."], FACE),
              (home + .7, ["What you have,", "and what is due."], "Balances can be hidden when others can see", (8.68, show - .04))],
        path=(["Sign in", "Face ID", "Home", "Coming up"],
              [(None, 0), (use + .2, 1), (home, 2), (11.9, 3)]),
        cam=[(use - .1, "mid", .62, .9), (face - .1, "near", .76, .8), (home + 1.0, "near", .22, .9),
             (hide - .1, "near", .22, .5), (show + .6, "near", .24, .5), (14.3, "wide", .5, 1.2)],
        chimes=[(home, "success")])

def scan_qr():
    c = "I06c-scan-qr"
    scan, found, amount = at(c, "Scan QR"), at(c, "Code found"), at(c, "Amount")
    done, confirm = at(c, "Done"), at(c, "Confirm payment")
    face, paid = at(c, "Confirm with Face ID"), at(c, "Receipt")
    return PhoneShot(
        c, [h(0.4, 1.3), p(0.4, 2.2, 1.15), p(3.6, 5.0, 1.1), p(5.8, 9.4, 2.0), p(10.2, 11.0, 1.2), p(12.5, 13.6, 1.2),
            p(14.5, 17.9, 1.3), h(17.9, 0.6)],
        side="L", calls=[
               (at(c, "Receipt") + .5, ("u", -.05), (40, 580, 1170, 1140), "Paid")],
        chapter=2, kick="At the counter",
        caps=[(None, ["Scan a code", "to pay a shop."], "A proposed integration. The scanner is simulated"),
              (amount, ["Check the name,", "then pay."], "A proposed integration. The scanner is simulated")],
        path=(["Home", "Scan QR", "Amount", "Face ID", "Receipt"],
              [(None, 0), (scan + .3, 1), (amount - .3, 2), (face - .2, 3), (paid, 4)]),
        cam=[(scan - .1, "near", .46, .7), (scan + 1.2, "mid", .4, .8), (amount - .1, "near", .60, .8),
             (done, "near", .72, .6), (confirm - .1, "mid", .65, .6), (paid + 1.0, "near", .32, .8)],
        chimes=[(paid + .1, "success")])

def send_amma():
    c = "I04-send-amma"
    menu, send, to = at(c, "Quick actions"), at(c, "Send money"), at(c, "To")
    payee, amount = at(c, "Saved payee"), at(c, "Amount")
    done, rails = at(c, "Done"), at(c, "Fee and arrival")
    purpose, cont = at(c, "Purpose of payment"), at(c, "Continue")
    confirm, face, sent = at(c, "Confirm payment"), at(c, "Confirm with Face ID"), at(c, "Receipt")
    return PhoneShot(
        c, [h(1.2, 0.7), p(1.2, 2.3, 1.1), p(3.0, 3.9, 1.0), p(4.9, 5.5, 1.0), p(6.5, 9.7, 2.0), p(10.6, 11.6, 1.1),
            p(11.6, 14.7, 2.0), p(16.3, 18.5, 1.1), p(19.3, 22.9, 2.2), p(25.3, 27.0, 1.15), p(28.1, 29.2, 1.1),
            p(29.2, 31.8, 1.1), h(31.8, 1.8)],
        side="C", calls=[(rails + .15, at(c, "Purpose of payment") - .1, (45, 990, 1165, 1660), "Fee and arrival"),
               (at(c, "Review") + .9, at(c, "Confirm payment") + .1, (40, 600, 1170, 1360), "Check it once"),
               (sent + .6, ("u", -.05), (40, 560, 1170, 1210), "Sent")],
        chapter=1, kick="Sending money to Amma",
        caps=[(None, ["Find Amma", "by her nickname."], "One button starts every payment"),
              (rails + .1, ["Fee and arrival,", "before you choose."], "Illustrative fees"),
              (at(c, "Review") + .1, ["Check it once,", "then Face ID."], FACE),
              (sent + .3, ["Sent, with a", "reference to keep."], None)],
        path=(["Home", "Quick actions", "Payee", "Amount", "Review", "Sent"],
              [(None, 0), (menu + .3, 1), (to, 2), (amount - .2, 3), (cont + 2.4, 4), (sent, 5)]),
        cam=[(menu - .1, "near", .76, .8), (send, "near", .70, .5), (to - .1, "near", .42, .6),
             (payee - .5, "near", .40, .7), (amount + .9, "near", .68, .7), (rails - .2, "near", .62, .8),
             (purpose + .3, "mid", .65, .5), (cont + 2.8, "near", .36, .7), (face - .1, "mid", .45, .5),
             (sent + 1.0, "near", .30, .9)],
        chimes=[(sent + .1, "success")])
