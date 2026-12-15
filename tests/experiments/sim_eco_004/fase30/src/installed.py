"""Contagem única de primeiras instalações por peça, segundo a T3."""
import pandas as pd
def summarize(path):
    data=[]
    for a in pd.read_csv(path,usecols=['etapa','instalacoes','origem','tipo','divisao'],chunksize=180000):
        a=a[(a.etapa=='instalacao')&(a.instalacoes==1)&(a.origem!='abertura')]
        data.append(a.groupby(['divisao','origem','tipo']).size())
    return pd.concat(data).groupby(level=[0,1,2]).sum().rename('n').reset_index()
