# g52-killswitch-tech-challenge

Liga e desliga os ambientes do G52 Tech Challenge na ordem certa, para controlar o custo na AWS. Não faz parte da entrega.

## Uso

Em **Actions > Killswitch > Run workflow**, escolha a ação de cada ambiente:

| Opção | O que faz |
|---|---|
| `destroy` | Serviços (OS, Billing e Execution) e Lambda em paralelo, depois EKS e SQS, por fim RDS |
| `deploy` | RDS e SQS em paralelo, depois EKS (com o RDS pronto) e Lambda (com a SQS pronta), por fim os serviços em paralelo |
| `nada` | Não mexe no ambiente |

O contrato (`g52-api-tech-challenge-v1-ext`) fica de fora: parado não custa nada, e o deploy dos serviços atualiza o endereço do ALB na stage.

O padrão é `destroy` nos três. Os ambientes rodam em paralelo, e dentro de cada um uma etapa só começa quando a anterior termina com sucesso.

Cada etapa dispara o workflow **Deploy manual** do repositório, a partir da mesma branch dos pipelines (dev na `develop`, hom na última `release/v*`, prod na `main`), e acompanha até o fim. O valor de `destroy` passado vale mais que o do tfvars ou do `.pipes.yml`, mas nada é commitado: o próximo pipeline normal volta a seguir o arquivo.

## Configuração

Segredo `GH_OPS_TOKEN`: fine-grained PAT com **Actions: read and write** e **Contents: read** nos repositórios abaixo. O workflow **Deploy manual** precisa estar na `main` de cada um, porque o GitHub só dispara por API workflows que existem na branch padrão.

- `g52-infra-rds-tech-challenge`
- `g52-infra-eks-tech-challenge`
- `g52-infra-sqs-tech-challenge`
- `g52-lambda-tech-challenge`
- `g52-os-service-tech-challenge`
- `g52-billing-service-tech-challenge`
- `g52-execution-service-tech-challenge`
