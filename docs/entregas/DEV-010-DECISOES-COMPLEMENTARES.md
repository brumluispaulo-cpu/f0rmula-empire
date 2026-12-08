# DEV-010 — decisões complementares aprovadas pelo criador

08/12/2026 — aprovação expressa na conversa de coordenação. Complementa as decisões D01–D09 (PR #48) e responde ao anexo A da especificação proposta (PR #53).

| ID | Decisão aprovada |
| --- | --- |
| PD-01 | Grafia oficial: Formula Empire Manager, sem acento. |
| PD-02 | Utilizar a nova marca tanto no launcher quanto nos textos internos. |
| PD-03 | Definir agora com.formulaempire.manager, sujeito à verificação de disponibilidade. |
| PD-04 | Versão interna 0.1.0, igual à versão do APK. |
| PD-05 | Priorizar as artes aprovadas. Caso indisponíveis, utilizar temporariamente os recursos padrão. |
| PD-06 | Keystore exclusivo de testes, estável, guardado localmente e com senha própria. Não compartilhar senhas pelo chat. |
| PD-07 | Utilizar ambiente autorizado com acesso às dependências. Como alternativa, compilar no computador do criador. |
| PD-08 | PENDENTE — aceite das licenças do Android SDK. |
| PD-09 | Incrementar versionCode a cada novo APK entregue; primeiro APK mantém versionCode 1 conforme D01. |
| PD-10 | Metas de desempenho informativas na v0.1.0, registrando eventuais desvios. |
| PD-11 | Testar inicialmente no aparelho do criador. Manter os demais testes pendentes. |
| PD-12 | Executar teste de uso contínuo e migração de saves, quando viável. |
| PD-13 | Medir FPS com ferramentas do Android, sem acrescentar código de diagnóstico. |
| PD-14 | Entregar APK preferencialmente pela conversa, com Google Drive como alternativa. |
| PD-15 | Manter versões verificadas e registrar a limitação do cache Maven. |
| PD-16 | Priorizar DEV-009, decisões aprovadas e especificação DEV-010, respeitando CI, auditoria e autorização. |

## Condições e limites

As demais decisões permanecem pendentes. PD-03 não garante reserva do identificador em loja de aplicativos; registrar a verificação possível e suas limitações, sem inventar disponibilidade. PD-06 proíbe publicação do keystore e de segredos no GitHub e compartilhamento de senhas por chat; o build deve empregar um mecanismo seguro autorizado ou ocorrer na máquina do criador. Não presumir que existe armazenamento seguro no ambiente remoto. PD-07 não permite contornar restrições de rede. PD-08 exige aceite explícito conforme os termos aplicáveis do SDK; não aceitar em nome do criador. PD-15 não autoriza automaticamente mudanças nas ferramentas.

A especificação no PR #53 deve ser reconciliada com estas decisões, inclusive os procedimentos de assinatura, recursos visuais, versão, marca e teste físico. O diagnóstico TEC-002.1 continua adiado. Este registro não autoriza implementação, build, aceitação de licenças ou merge. Cumprir as dependências do DEV-009 e o procedimento de proteção da main. Nenhuma decisão adicional é inferida deste registro.
