/* Extract default sprite preferences via documented OS2.x API, no modification. */
#include <exec/types.h>
#include <intuition/intuitionbase.h>
#include <intuition/preferences.h>
#include <proto/exec.h>
#include <proto/intuition.h>
#include <proto/dos.h>
struct IntuitionBase *IntuitionBase;
static struct Preferences prefs;
static char out[512];static unsigned n;
static void str(const char *s){while(*s)out[n++]=*s++;}
static void h(unsigned v){unsigned i;for(i=0;i<4;i++)out[n++]="0123456789ABCDEF"[(v>>(12-4*i))&15];}
int main(void){unsigned i;IntuitionBase=(struct IntuitionBase*)OpenLibrary("intuition.library",36);if(!IntuitionBase)return 20;if(!GetDefPrefs(&prefs,sizeof(prefs))){CloseLibrary((struct Library*)IntuitionBase);return 20;}
str("INTUITION ");h(IntuitionBase->LibNode.lib_Version);str(".");h(IntuitionBase->LibNode.lib_Revision);str("\nOFFSET ");h((UWORD)(WORD)prefs.XOffset);str(" ");h((UWORD)(WORD)prefs.YOffset);str("\nCOLORS ");h(prefs.color17);str(" ");h(prefs.color18);str(" ");h(prefs.color19);str("\nSPRITE\n");for(i=0;i<POINTERSIZE;i++){h(prefs.PointerMatrix[i]);str((i&1)?"\n":" ");}CloseLibrary((struct Library*)IntuitionBase);return Write(Output(),out,n)==n?0:20;}
