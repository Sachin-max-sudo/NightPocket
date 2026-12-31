package in.nightpocket.beta;
final class ReportFormTest {
    static int checks;
    static void expect(boolean c){checks++;if(!c)throw new AssertionError("case "+checks);}
    static final class Memory implements ReportForm.LocalStore{
        String draft="",saved;boolean ok=true;
        public String draft(){return draft;}
        public void putDraft(String value){draft=value;}
        public boolean putSaved(String report){if(!ok)return false;saved=report;return true;}
    }
    public static void main(String[] args){
        Memory store=new Memory();ReportForm first=new ReportForm(store);
        expect(first.complaint().equals(""));expect(first.withComplaint("VERSION").endsWith("(None)"));expect(store.saved==null);
        first.updateDraft("Banner still visible\nSound stays on.");
        expect(store.draft.equals(first.complaint()));expect(store.saved==null);
        // Simulates close and reopen without Save draft: only the draft exists.
        ReportForm reopened=new ReportForm(store);expect(reopened.complaint().equals(first.complaint()));expect(store.saved==null);
        expect(reopened.withComplaint("KeepMoon 0.7.10").contains("Banner still visible"));
        expect(reopened.saveLocally("KeepMoon 0.7.10 \n16 checks"));expect(store.saved.contains("16 checks")&&store.saved.contains("Sound stays on."));
        reopened.updateDraft("new draft");expect(store.saved.contains("Sound stays on."));
        store.ok=false;expect(!reopened.saveLocally("new report"));expect(store.saved.contains("16 checks"));
        reopened.updateDraft("x".repeat(2100));expect(reopened.complaint().length()==2000);
        expect(ReportForm.bounded("x".repeat(1999)+"😀").length()==1999);
        expect(ReportForm.bounded(null).equals(""));
        System.out.println("Local Report & Complaint: "+checks+" cases passed");
    }
}
