/* Mehmet Karadeniz, 2026-2027 — test kapsayıcısı için en küçük sudo taklidi.
   Yalnız şunları destekler: sudo -S -p '' -v | sudo -S -p '' komut... | sudo -k
   Parolayı stdin'den okur, /etc/shadow'daki özetle crypt() ile karşılaştırır; çağıran sudo grubunda olmalı. */
#define _GNU_SOURCE
#include <crypt.h>
#include <grp.h>
#include <pwd.h>
#include <shadow.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
int main(int argc, char **argv) {
  int i = 1, dogrula = 0, stdin_p = 0;
  for (; i < argc && argv[i][0] == '-'; i++) {
    if (!strcmp(argv[i], "-S")) stdin_p = 1;
    else if (!strcmp(argv[i], "-v")) dogrula = 1;
    else if (!strcmp(argv[i], "-k")) return 0;
    else if (!strcmp(argv[i], "-p")) i++;
    else if (!strcmp(argv[i], "--")) { i++; break; }
  }
  uid_t u = getuid();
  if (u != 0) {
    struct passwd *pw = getpwuid(u); if (!pw) return 1;
    struct group *g = getgrnam("sudo"); int uye = 0;
    if (g) for (char **m = g->gr_mem; *m; m++) if (!strcmp(*m, pw->pw_name)) uye = 1;
    if (!uye) { fprintf(stderr, "%s is not in the sudoers file.\n", pw->pw_name); return 1; }
    if (!stdin_p) { fprintf(stderr, "taklit: yalnız -S\n"); return 1; }
    char satir[512]; if (!fgets(satir, sizeof satir, stdin)) return 1;
    satir[strcspn(satir, "\n")] = 0;
    struct spwd *sp = getspnam(pw->pw_name); if (!sp) return 1;
    char *c = crypt(satir, sp->sp_pwdp); memset(satir, 0, sizeof satir);
    if (!c || strcmp(c, sp->sp_pwdp)) { fprintf(stderr, "Sorry, try again.\n"); return 1; }
  }
  if (dogrula || i >= argc) return 0;
  if (setgid(0) || setuid(0)) return 1;
  execvp(argv[i], argv + i); perror("exec"); return 127;
}
