#!/usr/bin/env bash

log_info() {
  echo "[info] $*"
}

log_warn() {
  echo "[warn] $*" >&2
}

log_error() {
  echo "[error] $*" >&2
}