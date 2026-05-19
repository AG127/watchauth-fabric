#!/usr/bin/env bash
# Run Spring Boot with JDK 17 (required for Fabric Gateway). Use: ./run-dev.sh [--server.port=8081]
set -euo pipefail
cd "$(dirname "$0")"

pick_java17() {
  local candidates=(
    "/opt/homebrew/opt/openjdk@17"
    "/usr/local/opt/openjdk@17"
    "${JAVA_HOME_17:-}"
  )
  for d in "${candidates[@]}"; do
    [ -z "$d" ] && continue
    if [ -x "$d/bin/java" ]; then
      export JAVA_HOME="$d"
      export PATH="$JAVA_HOME/bin:$PATH"
      return 0
    fi
  done
  return 1
}

if ! pick_java17; then
  echo "JDK 17 not found. Install: brew install openjdk@17" >&2
  exit 1
fi

echo "Using JAVA_HOME=$JAVA_HOME"
java -version

if [ "$#" -eq 0 ]; then
  exec mvn spring-boot:run
fi
exec mvn spring-boot:run -Dspring-boot.run.arguments="$*"
