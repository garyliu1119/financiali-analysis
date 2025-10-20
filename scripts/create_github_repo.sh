#!/usr/bin/env bash
# Create and push this project to GitHub using the GitHub CLI (gh).
# Usage: ./scripts/create_github_repo.sh -n <repo-name> [-o <owner>] [-v public|private] [-d "description"]
# Example: ./scripts/create_github_repo.sh -n stock-query -v public -d "Stock query tool"

set -euo pipefail

print_usage(){
  cat <<EOF
Usage: $0 -n <repo-name> [-o <owner>] [-v public|private] [-d "description"]

Options:
  -n  Repository name (required)
  -o  Owner or organization (optional). If omitted, repo is created under your GitHub user.
  -v  Visibility: public or private (default: public)
  -d  Description (optional)
  -h  Show this help

This script requires the GitHub CLI (gh) to be installed and authenticated:
  https://cli.github.com/manual/installation
To authenticate: gh auth login

The script will:
  - initialize git (if needed),
  - create an initial commit (if none exists),
  - create the GitHub repo using gh,
  - add remote and push the current branch (main) to origin.
EOF
}

REPO_NAME=""
OWNER=""
VISIBILITY="public"
DESCRIPTION=""

while getopts ":n:o:v:d:h" opt; do
  case ${opt} in
    n ) REPO_NAME="$OPTARG" ;;
    o ) OWNER="$OPTARG" ;;
    v ) VISIBILITY="$OPTARG" ;;
    d ) DESCRIPTION="$OPTARG" ;;
    h ) print_usage; exit 0 ;;
    \? ) echo "Invalid option: -$OPTARG" >&2; print_usage; exit 1 ;;
    : ) echo "Missing option argument for -$OPTARG" >&2; print_usage; exit 1 ;;
  esac
done

if [ -z "$REPO_NAME" ]; then
  echo "Error: -n <repo-name> is required"
  print_usage
  exit 1
fi

# Check gh
if ! command -v gh >/dev/null 2>&1; then
  echo "gh (GitHub CLI) is not installed. Install it: https://cli.github.com/"
  exit 1
fi

# Ensure we are inside the project root
PROJECT_ROOT=$(pwd)

# Initialize git if needed
if [ ! -d .git ]; then
  echo "Initializing git repository..."
  git init
fi

# Create initial commit if none exists
if ! git rev-parse --verify HEAD >/dev/null 2>&1; then
  echo "Creating initial commit..."
  git add --all || true
  git commit -m "chore: initial commit" || true
fi

# Ensure main branch
git branch -M main || true

REMOTE_URL=""
if [ -n "$OWNER" ]; then
  REMOTE_TARGET="$OWNER/$REPO_NAME"
else
  REMOTE_TARGET="$REPO_NAME"
fi

# Attempt to create repo using gh. Non-interactive: --confirm
if gh repo create "$REMOTE_TARGET" --${VISIBILITY} --source="$PROJECT_ROOT" --remote=origin --push --description "$DESCRIPTION" --confirm; then
  echo "Repository created and pushed to origin/$ (REMOTE_TARGET)"
  exit 0
else
  echo "gh repo create failed (repo might already exist). Attempting to set remote and push..."
fi

# If creation failed (likely because repo exists), try to set remote URL and push
# Get remote URL (SSH preferred)
if [ -n "$OWNER" ]; then
  REMOTE_URL_SSH="git@github.com:$OWNER/$REPO_NAME.git"
  REMOTE_URL_HTTPS="https://github.com/$OWNER/$REPO_NAME.git"
else
  # using authenticated user, try to infer username via gh api
  GH_USER=$(gh api user --jq '.login' 2>/dev/null || true)
  if [ -n "$GH_USER" ]; then
    REMOTE_URL_SSH="git@github.com:$GH_USER/$REPO_NAME.git"
    REMOTE_URL_HTTPS="https://github.com/$GH_USER/$REPO_NAME.git"
  else
    REMOTE_URL_SSH=""
    REMOTE_URL_HTTPS=""
  fi
fi

# Prefer SSH remote if available
if [ -n "$REMOTE_URL_SSH" ]; then
  REMOTE_URL="$REMOTE_URL_SSH"
elif [ -n "$REMOTE_URL_HTTPS" ]; then
  REMOTE_URL="$REMOTE_URL_HTTPS"
else
  echo "Could not determine remote URL. Please add remote manually."
  exit 1
fi

# Add or update origin remote
if git remote get-url origin >/dev/null 2>&1; then
  echo "Remote 'origin' already exists. Updating URL to $REMOTE_URL"
  git remote set-url origin "$REMOTE_URL"
else
  echo "Adding remote origin -> $REMOTE_URL"
  git remote add origin "$REMOTE_URL"
fi

# Push
echo "Pushing to origin main..."
git push -u origin main

echo "Done. Repository is available at: https://github.com/${OWNER:-$GH_USER}/$REPO_NAME"
