import json,subprocess
from pathlib import Path
F=Path(__file__).resolve().parents[2]/"footage"
IOS=[1206,2622]; WEB=[1920,1080]; TAB=[1668,2224]; PH=[1170,2532]
P=[# id, platform, theme, chapter, size, description
("I01-signin-home","ios","light",1,IOS,"Launch > sign-in screen > Face ID (simulated) > Home at a glance > hide balance > show balance > scroll to bill due under Coming up"),
("I02-pay-bill","ios","light",2,IOS,"Home > Coming up > electricity bill > Continue > review > authorise (Face ID, simulated) > receipt > Done > Home balance has changed"),
("I03-find-payment","ios","light",3,IOS,"Home > Everyday Savings > search > open transaction > receipt > Share (system share sheet)"),
("I04-send-amma","ios","light",4,IOS,"Home > quick-action menu > Send money > To > search 'amma' > saved payee Dinithi Perera (nickname Amma) > keypad amount > fee and arrival > purpose > review > Face ID > sent"),
("I05a-not-enough","ios","light",5,IOS,"Send money form: amount above balance is caught on the form, Continue stays off"),
("I05b-unknown-result","ios","light",5,IOS,"Home > Transfer > own accounts > review > Face ID (bank timeout simulated by test code) > 'We can't confirm this yet. Do not send it again' > Open transaction history"),
("I06a-card-freeze-limit","ios","light",6,IOS,"Cards tab > Freeze > Unfreeze > Limits > drag daily limit > Save"),
("I06b-pay-card","ios","light",6,IOS,"Cards tab > credit card > Pay this card > Minimum > review > Face ID > Payment complete"),
("I06c-scan-qr","ios","light",6,IOS,"Home quick action > Scan QR (labelled proposed integration) > scanner finds code > amount > review > Face ID > Payment complete"),
("I08a-insights","ios","light",8,IOS,"Home > Plan ahead > Insights: categories, change month"),
("I08b-open-fd","ios","light",8,IOS,"Home > Deposits and loans > Open a fixed deposit > amount/term, maturity preview (6 then 12 months) > confirm > opened"),
("I08c-loan-schedule","ios","light",8,IOS,"Home > Deposits and loans > Loans > Personal loan > repayment schedule"),
("I09a-theme-switch","ios","light>dark",9,IOS,"More > Appearance and accessibility > Dark: the app turns dark on screen > back to Home"),
("I09b-notifications","ios","dark",9,IOS,"Home > bell > notifications > open security alert > review devices"),
("I09c-security","ios","dark",9,IOS,"More > Security > remove a device (confirm) > Transaction limits > lower a limit > save"),
("I09d-large-text-simple","ios","dark",9,IOS,"More > Appearance and accessibility > Larger text & simple view > Home in simple view"),
("W07a-dashboard-transfer","web","light",7,WEB,"Dashboard > New payment (morph) > Other bank > saved payee Amma > amount, purpose > review > authorise > receipt"),
("W07b-search-filter","web","light",7,WEB,"Dashboard > Accounts > search transactions > filters > open a transaction"),
("W07c-statement","web","light",7,WEB,"Accounts > Statement > choose period and format > download"),
("W07d-tablet","web","light",7,TAB,"Same portal at tablet width (834x1112 CSS): dashboard > navigate > accounts"),
("W07e-phone","web","light",7,PH,"Same portal at phone width (390x844 CSS): dashboard > New payment > navigate"),
("W09a-theme-switch","web","light>dark",9,WEB,"Dashboard > top-bar Theme button > Dark: the portal turns dark on screen > Accounts > Home"),
("W09b-notifications-security","web","dark",9,WEB,"Dashboard > bell > security alert > Review devices > remove Galaxy S24"),
]
def build(meta):
    out=[]
    for i,pl,th,ch,size,desc in P:
        m=meta.get(i,{})
        e={"id":i,"file":i+".mp4","platform":pl,"theme":th,"chapter":ch,"size":size,"fps":60,"description":desc,"status":"planned","duration":None,"events":[]}
        e.update(m); out.append(e)
    return {"notes":"events: t in seconds from clip start; x,y in source pixels. types: tap, type, drag (x,y > x2,y2), scroll, screen, result. iOS clips have NO baked tap indicator (draw it in the edit); web clips have a baked cursor and click ring.","clips":out}
if __name__=="__main__":
    metaf=F/"meta"
    meta={p.stem:json.loads(p.read_text()) for p in metaf.glob("*.json")} if metaf.exists() else {}
    (F/"manifest.json").write_text(json.dumps(build(meta),indent=1)+"\n")
    print("clips",len(P),"done",sum(1 for p in P if p[0] in meta))
