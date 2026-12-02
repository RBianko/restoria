const { Plugin } = require("obsidian");

const COMMENT = " %% claude:  %%";
const COMMENT_CURSOR = COMMENT.length - 3;
const TASK = "- [ ]  #claude";
const TASK_CURSOR = 6;

module.exports = class ClaudeNotes extends Plugin {
  async onload() {
    this.addCommand({ id: "comment", name: "Комментарий для Claude", icon: "message-square-plus", editorCallback: (editor) => this.comment(editor) });
    this.addCommand({ id: "task", name: "Задача для Claude", icon: "list-todo", editorCallback: (editor) => this.task(editor) });
    this.registerEvent(this.app.workspace.on("editor-menu", (menu, editor) => {
      menu.addItem((item) => item.setTitle("Комментарий для Claude").setIcon("message-square-plus").onClick(() => this.comment(editor)));
      menu.addItem((item) => item.setTitle("Задача для Claude").setIcon("list-todo").onClick(() => this.task(editor)));
    }));
  }

  comment(editor) {
    const line = editor.getCursor("to").line;
    const text = editor.getLine(line);
    const trimmed = text.trimEnd();
    // Inside a table row the comment goes into the last cell, otherwise it would add a column.
    const ch = trimmed.startsWith("|") && trimmed.endsWith("|") && trimmed.length > 1 ? trimmed.length - 1 : text.length;
    editor.replaceRange(COMMENT, { line, ch });
    editor.setCursor({ line, ch: ch + COMMENT_CURSOR });
    editor.focus();
  }

  task(editor) {
    const line = editor.getCursor("to").line;
    const text = editor.getLine(line);
    if (text.trim() === "") {
      editor.replaceRange(TASK, { line, ch: 0 }, { line, ch: text.length });
      editor.setCursor({ line, ch: TASK_CURSOR });
    } else {
      editor.replaceRange("\n" + TASK, { line, ch: text.length });
      editor.setCursor({ line: line + 1, ch: TASK_CURSOR });
    }
    editor.focus();
  }
};
