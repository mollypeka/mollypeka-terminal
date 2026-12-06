# OmniRoute: roteador local que junta várias IAs (inclusive planos gratuitos) num endereço só.
# Projeto de terceiros (github.com/diegosouzapw/OmniRoute), não da Anthropic.
OMNI_URL="http://localhost:20128/v1"
OMNI_LOG="$MPT_HOME/omniroute.log"

mpt_omniroute_rodando() { curl -s -o /dev/null --connect-timeout 2 --max-time 4 "http://localhost:20128/"; }

mpt_omniroute_iniciar() {
  mpt_omniroute_rodando && return 0
  tem omniroute || return 1
  nohup omniroute >"$OMNI_LOG" 2>&1 &
  echo $! > "$MPT_HOME/omniroute.pid"
  local i; for i in $(seq 1 30); do sleep 1; mpt_omniroute_rodando && return 0; done
  return 1
}
