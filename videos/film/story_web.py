"""The web portal workflows. The cursor and click ring are part of the recording."""
from ev import at, p, h
from shots import WebShot

def transfer():
    c = "W07a-dashboard-transfer"
    new, other, amma = at(c, "New payment"), at(c, "Other bank"), at(c, "Saved payee")
    fee, purpose = at(c, "Fee and arrival"), at(c, "Purpose of payment")
    review, cont, send, sent = at(c, "Review payment"), at(c, "Continue to"), at(c, "Send"), at(c, "Receipt")
    return WebShot(
        c, [p(1.4, 3.3, 1.2), p(3.3, 5.7, 1.2), p(6.6, 8.3, 1.4), p(9.1, 12.9, 1.7), p(12.9, 14.0, 1.5),
            p(14.9, 15.7, 1.0), p(17.6, 20.0, 1.4), p(20.6, 24.2, 2.2), p(25.0, 28.2, 1.25)],
        chapter=3, kick="At the desk",
        calls=[(new + 1.7, other - .15, (1060, 100, 1600, 370), "New payment", (520, 640, 1.2)),
               (fee + 1.25, purpose - .1, (400, 150, 1290, 430), "Fee and arrival", (845, 760, 1.0)),
               (sent + .5, ("u", -.05), (735, 300, 1525, 585), "Money sent", (1130, 870, 1.0))],
        caps=[(None, ["Start any payment from one button."], None),
              (fee + 1.15, ["Fee and arrival, before you send."], "Illustrative fees"),
              (17.8, ["Check, authorise, done."], "Demo code, no real payment")],
        path=(["Dashboard", "New payment", "Details", "Review", "Authorise", "Receipt"],
              [(None, 0), (new, 1), (other + 1.5, 2), (review + 2.2, 3), (cont + 1.2, 4), (sent, 5)]),
        cam=[(new - .2, 1.08, .80, .10, .9), (other - .1, 1.08, .76, .14, .6), (amma - .3, .92, .36, .50, .9),
             (fee + .4, 1.05, .36, .62, 1.0), (purpose - .1, 1.0, .40, .62, .8), (review + 2.2, .96, .52, .52, .9),
             (cont - .1, .96, .50, .70, .7), (send - 1.6, 1.12, .57, .58, .8), (sent + 1.0, .95, .52, .42, 1.0)],
        chimes=[(sent + .1, "success")])

def search():
    c = "W07b-search-filter"
    open_, typed, result = at(c, "Everyday"), at(c, "keells"), at(c, "Search results")
    txn, receipt = at(c, "Open transaction"), at(c, "Transaction receipt")
    out, filters, dining = at(c, "Money out"), at(c, "Filters"), at(c, "Money out, Dining")
    return WebShot(
        c, [p(7.3, 10.6, 1.5), p(11.3, 15.6, 1.45), p(19.0, 23.2, 1.9), p(23.2, 26.0, 1.4), h(26.0, 0.9)],
        chapter=3, kick="Finding a payment",
        calls=[(receipt + .2, receipt + 1.5, (1320, 90, 1905, 690), "Transaction details", (640, 600, 1.1))],
        caps=[(None, ["Search by name, then open the receipt."], None),
              (out - .9, ["Or narrow it down with filters."], None)],
        path=(["Accounts", "Everyday Savings", "Search", "Receipt", "Filters"],
              [(None, 1), (typed - .2, 2), (txn + .3, 3), (out - .5, 4)]),
        cam=[(typed - .2, 1.05, .34, .22, .8), (result + .2, .98, .52, .40, .9), (txn - .1, .98, .42, .40, .6),
             (receipt - .6, 1.0, .80, .40, .9), (out - .3, 1.0, .46, .25, .9), (dining + .2, .96, .50, .42, 1.0)])

def statement():
    c = "W07c-statement"
    st, last, get, done = at(c, "Statement"), at(c, "Last 90"), at(c, "Get statement"), at(c, "Statement downloaded")
    return WebShot(
        c, [p(6.2, 7.6, 1.2), p(8.2, 9.8, 1.2), p(10.8, 14.2, 1.25)],
        chapter=3, kick="Statements",
        calls=[
               (done + .2, ("u", -.05), (806, 986, 1114, 1046), "Saved to the computer", (1500, 930, 1.35))],
        caps=[(None, ["Download a statement in a few clicks."], None)],
        path=(["Accounts", "Everyday Savings", "Statement", "Download"],
              [(None, 1), (st, 2), (get, 3)]),
        cam=[(st - .1, 1.05, .82, .2, .7), (last - .1, 1.02, .80, .25, .7), (get - .1, 1.02, .80, .32, .5),
             (done + .6, .9, .52, .72, 1.0)],
        chimes=[(done, "success")])

def theme():
    c = "W09a-theme-switch"
    th, dark, result = at(c, "Theme"), at(c, "Dark"), at(c, "The portal is dark")
    accounts, home = at(c, "Accounts"), at(c, "Home")
    return WebShot(
        c, [p(1.6, 3.2, 1.25), p(3.9, 6.6, 1.1), p(10.3, 12.9, 1.15)],
        chapter=5, kick="The portal, in the evening", dark=1.0, side="P", companion=("I09a-theme-switch", 13.4),
        caps=[(None, ["Light or dark on the web portal too."], None)],
        path=(["Dashboard", "Theme", "Dark"], [(None, 0), (th, 1), (dark, 2)]),
        cam=[(th - .1, 1.15, .84, .14, .8), (dark + .1, 1.15, .82, .18, .4), (result + 1.7, "wide", .5, .5, 1.1),
             (12.5, .84, .45, .38, 1.0)])

def security():
    c = "W09b-notifications-security"
    bell, sec, removed = at(c, "Notifications"), at(c, "Security"), at(c, "Device removed")
    return WebShot(c, [p(0.5, 9.0, 1.3)], chapter=5, kick="Alerts on the web", dark=1.0,
                   caps=[(None, ["Alerts and devices, on the web too."], None)],
                   path=(["Dashboard", "Notifications", "Security"], [(None, 0), (bell, 1), (sec, 2)]),
                   chimes=[(removed, "success")])
