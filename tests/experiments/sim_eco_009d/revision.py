"""A3-R acrescenta uma trava para expansão de infraestrutura."""
def affordable(t):
    monthly=t.wage+t.maintenance+sum(loan[2] for loan in t.loans)
    return 12*monthly*5 <= 3*t.guarantee

def revise(src):
    key='    standard=planning.plan'
    assert src.count(key)==1
    return src.replace(key,'''    from revision import affordable
    decide=T.decide
    def reviewed(t,noise):
        budget=decide(t,noise)
        if budget[1] and not affordable(t):
            t.audit['obras_vetadas009d']+=1
            budget[1]=0
        return budget
    T.decide=reviewed

'''+key)

def selective(text):
    key='            options = []\n            for k, n in self.f.items():'
    assert text.count(key)==1
    return text.replace(key,'''            options = []
            from revision import affordable
            limited = self.budget[1] > 0 and not affordable(self)
            if limited:
                self.audit['obras_vetadas009d'] += 1
            for k, n in self.f.items():
                if limited and k not in ('fabrica','almoxarifado'):
                    continue''')
