![Linux](https://img.shields.io/badge/Linux-Compatible-green)
![Intel](https://img.shields.io/badge/CPU-Intel-blue)
![Status](https://img.shields.io/badge/status-active-success)

# Throttled Profile Manager (Linux)
# Throttled Profile Manager (Linux)

Controle avançado de potência e temperatura da CPU em Linux utilizando `throttled`, com foco em notebooks como o Dell G15.

Este projeto permite alternar rapidamente entre perfis de desempenho, simulando o comportamento de ferramentas proprietárias como Alienware Command Center, porém com total controle e transparência.

---

## 🎯 Objetivo

- Melhorar desempenho em jogos
- Controlar temperatura da CPU
- Evitar throttling agressivo
- Criar perfis otimizados para diferentes cenários

---

## ⚙️ Perfis Disponíveis

### Gamer (Alto Desempenho)

PL1: 65W
PL2: 100W
Temp: 84°C

- Boost mais agressivo
- Melhor performance em jogos
- Controle térmico estável

---

### Trabalho / Silencioso

PL1: 45W
PL2: 65W
Temp: 90°C

- Menor consumo
- Menos ruído
- Ideal para uso diário

---

## 📦 Requisitos

Arch / CachyOS:
sudo pacman -S throttled zenity polkit

Ubuntu / Debian:
sudo apt install throttled zenity policykit-1

Fedora:
sudo dnf install throttled zenity polkit

---

## 🚀 Ativação

sudo systemctl enable --now throttled

---

## 🧩 Scripts

Modo Gamer:
~/scripts/modo-gamer.sh

Modo Trabalho:
~/scripts/modo-trabalho.sh

---

## 🔧 Funcionamento

O projeto modifica automaticamente o arquivo:
/etc/throttled.conf

E reinicia o serviço:
sudo systemctl restart throttled

---

## 🖥️ Integração

- Atalhos .desktop
- Execução com um clique
- Possibilidade de integração com menus gráficos (Zenity)

---

## ⚠️ Observações

- Compatível principalmente com CPUs Intel
- O comportamento depende da refrigeração do sistema
- BIOS e firmware podem impor limites adicionais
- Use valores agressivos com cautela

---

## 💡 Insight Técnico

Este projeto utiliza:
- Controle de potência (PL1 / PL2)
- Limite térmico
- Gerenciamento via systemd

Para alcançar comportamento semelhante a soluções proprietárias, porém de forma aberta.

---

## 📌 Conclusão

É possível obter controle avançado de desempenho no Linux sem depender de software proprietário, mantendo flexibilidade e estabilidade.

---

## 📄 Licença

MIT License
