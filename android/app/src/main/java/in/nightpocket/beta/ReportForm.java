package in.nightpocket.beta;

/** Local-only complaint draft and user-triggered saved snapshot. No network or device identifiers. */
final class ReportForm {
    static final int MAX_COMPLAINT=2000;
    interface LocalStore {
        String draft();
        void putDraft(String value);
        boolean putSaved(String report);
    }
    private final LocalStore store;
    private String complaint;
    ReportForm(LocalStore store){this.store=store;complaint=bounded(store.draft());}
    static String bounded(String value){
        if(value==null)return "";
        if(value.length()<=MAX_COMPLAINT)return value;
        int end=MAX_COMPLAINT;
        if(Character.isHighSurrogate(value.charAt(end-1))&&Character.isLowSurrogate(value.charAt(end)))end--;
        return value.substring(0,end);
    }
    String complaint(){return complaint;}
    void updateDraft(String value){complaint=bounded(value);store.putDraft(complaint);}
    String withComplaint(String checklist){
        return checklist+"\n\nComplaint / comments:\n"+(complaint.trim().isEmpty()?"(None)":complaint);
    }
    boolean saveLocally(String checklist){return store.putSaved(withComplaint(checklist));}
}
