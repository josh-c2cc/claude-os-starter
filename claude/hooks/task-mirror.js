#!/usr/bin/env node
// Mirror TodoWrite state to a per-project markdown file under your vault's active-tasks/ dir.
// The vault location is read from the CLAUDE_VAULT env var (falls back to ~/claude-vault).
// Subcommands:
//   write  - called from PostToolUse:TodoWrite. Reads tool_input.todos from stdin JSON, writes the file.
//   check  - called from UserPromptSubmit. If the file's content hash differs from what we last wrote,
//            emits an <active-tasks-external-edit> context block on stdout so Claude can reconcile.

const fs = require("fs")
const path = require("path")
const os = require("os")
const crypto = require("crypto")

const VAULT_ROOT = process.env.CLAUDE_VAULT || path.join(os.homedir(), "claude-vault")
const VAULT_TASKS = path.join(VAULT_ROOT, "active-tasks")
const STATUS_MARK = { pending: "[ ]", in_progress: "[/]", completed: "[x]" }

function readStdin() {
	try {
		return fs.readFileSync(0, "utf-8")
	} catch {
		return ""
	}
}

function slug(cwd) {
	if (!cwd) return "ad-hoc"
	if (/^[a-zA-Z]:\\?$/.test(cwd)) return "ad-hoc"
	const base = path.basename(cwd)
	const s = base
		.toLowerCase()
		.replace(/[^a-z0-9-_]/g, "-")
		.replace(/-+/g, "-")
		.replace(/^-|-$/g, "")
	return s || "ad-hoc"
}

function hashBody(body) {
	return crypto.createHash("sha256").update(body).digest("hex").slice(0, 16)
}

function normalizedBody(todos) {
	return todos.map((t) => `- ${STATUS_MARK[t.status] || "[ ]"} ${t.content || ""}`).join("\n")
}

function parseFrontmatter(content) {
	const m = content.match(/^---\n([\s\S]*?)\n---\n([\s\S]*)$/)
	if (!m) return { meta: {}, body: content }
	const meta = {}
	for (const line of m[1].split("\n")) {
		const kv = line.match(/^(\w+):\s*(.*)$/)
		if (kv) meta[kv[1]] = kv[2].trim()
	}
	return { meta, body: m[2] }
}

function parseChecklistBody(body) {
	const items = []
	for (const line of body.split("\n")) {
		const m = line.match(/^- \[([ x/\-])\] (.+)$/)
		if (!m) continue
		const c = m[1]
		const status = c === "x" ? "completed" : c === "/" || c === "-" ? "in_progress" : "pending"
		items.push({ status, content: m[2].trim() })
	}
	return items
}

function buildFile(meta, todos) {
	const lines = ["---"]
	for (const [k, v] of Object.entries(meta)) lines.push(`${k}: ${v}`)
	lines.push("---", `# Active tasks — ${meta.project}`, "")
	for (const t of todos) lines.push(`- ${STATUS_MARK[t.status] || "[ ]"} ${t.content || ""}`)
	lines.push("")
	lines.push("<!-- Edit from any device. On your next Claude prompt in this project,")
	lines.push("     Claude reloads the file if its content hash has changed.")
	lines.push("     Status markers: [ ] pending  [/] in_progress  [x] completed -->")
	return lines.join("\n") + "\n"
}

function cmdWrite() {
	const raw = readStdin()
	if (!raw) return
	let input
	try {
		input = JSON.parse(raw)
	} catch {
		return
	}
	const cwd = input.cwd || process.cwd()
	const sessionId = String(input.session_id || "").slice(0, 8)
	const todos = (input.tool_input && input.tool_input.todos) || []
	if (!Array.isArray(todos) || todos.length === 0) return

	fs.mkdirSync(VAULT_TASKS, { recursive: true })
	const projectSlug = slug(cwd)
	const filePath = path.join(VAULT_TASKS, `${projectSlug}.md`)
	const meta = {
		session: sessionId,
		project: projectSlug,
		cwd,
		updated: new Date().toISOString(),
		hash: hashBody(normalizedBody(todos)),
	}
	fs.writeFileSync(filePath, buildFile(meta, todos))
}

function cmdCheck() {
	const raw = readStdin()
	if (!raw) return
	let input
	try {
		input = JSON.parse(raw)
	} catch {
		return
	}
	const cwd = input.cwd || process.cwd()
	const projectSlug = slug(cwd)
	const filePath = path.join(VAULT_TASKS, `${projectSlug}.md`)
	if (!fs.existsSync(filePath)) return

	const content = fs.readFileSync(filePath, "utf-8")
	const { meta, body } = parseFrontmatter(content)
	if (!meta.hash) return

	const items = parseChecklistBody(body)
	const currentHash = hashBody(normalizedBody(items))
	if (currentHash === meta.hash) return

	const block = [
		"<active-tasks-external-edit>",
		`File: ${filePath}`,
		"This file was edited outside this session (other device, manual edit in your notes app, etc.).",
		"It is now authoritative. Reconcile the in-session task list (TodoWrite) to match before continuing.",
		"",
		"Current file contents:",
		body.trim(),
		"</active-tasks-external-edit>",
		"",
	].join("\n")
	process.stdout.write(block)
}

const cmd = process.argv[2]
try {
	if (cmd === "write") cmdWrite()
	else if (cmd === "check") cmdCheck()
} catch {
	// Never block the user's prompt or the tool call on a hook failure.
	process.exit(0)
}
