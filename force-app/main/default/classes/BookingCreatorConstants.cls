/********************************************************************************
 * Class Name   : Constants
 * Created date : 
 * Created by   : 
 * Description  : 
 * 
 * Version  | Modified Date | Modified By      |  Description
 * ------------------------------------------------------------------------------
 * 1.0      | 17-11-2025    | Adarsh Puthalath | Initial version - For Role Hierarchy CSO
 * 1.1      | 17-11-2025    | MS               |  RoleHierarchy , getHierarchy ,getUser ,USER_HIERARCHY_FIELDS
 * ********************************************************************************/
public class BookingCreatorConstants {
    public static final Set<String> SALES_BOOKING_ALLOWED_PROFILES;
    public static final Set<String> SALES_EXECUTIVE_PROFILES;
    public static final Set<String> SALES_MANAGER_PROFILES;
    public static final Set<String> SALES_VP_PROFILES;
    public static final Set<String> SALES_CSO_PROFILES;
    public static final Set<String> SALES_BOOKING_ELIGIBLE_PROFILES;
    public static final String DER_INDIRECT_APPROVAL_PROCESS_API_NAME = 'DER_Approval_Indirect_Team';

    public static final String DER_APPROVAL_NAME_AGENCY_HOD = 'DER_Approval_Agency_Team';
    public static final List<String> AGENCY_HOD_PROFILE;

    static {
        AGENCY_HOD_PROFILE = Label.Agency_HOD_Profile_Name.split(',');
        SALES_BOOKING_ALLOWED_PROFILES = new Set<String>(Label.SALES_BOOKING_ALLOWED_PROFILES.split(','));
        SALES_EXECUTIVE_PROFILES = new Set<String>(Label.SALES_EXECUTIVE_PROFILES.split(','));
        SALES_MANAGER_PROFILES = new Set<String>(Label.SALES_MANAGER_PROFILES.split(','));
        SALES_VP_PROFILES = new Set<String>(Label.SALES_VP_PROFILES.split(','));
        SALES_CSO_PROFILES = new Set<String>(Label.SALES_CSO_PROFILES.split(','));
        SALES_BOOKING_ELIGIBLE_PROFILES = new Set<String>(Label.SALES_BOOKING_ELIGIBLE_PROFILES.split(','));
    }

    public static InventoryBookingControllerBulk.salesManagersWrapper getUserManagerDetails(User usr){
        InventoryBookingControllerBulk.salesManagersWrapper sManWrap = new InventoryBookingControllerBulk.salesManagersWrapper();
        String usrProfName = usr.Profile.Name;
        sManWrap.isSalesExecutiveValid = BookingCreatorConstants.SALES_BOOKING_ALLOWED_PROFILES.contains(usrProfName);
        if(SALES_EXECUTIVE_PROFILES.contains(usrProfName)){
            sManWrap.salesManagerName = getSalesManager(usr,SALES_MANAGER_PROFILES,false);
            sManWrap.salesManagerActive = Boolean.valueOf(getSalesManager(usr,SALES_MANAGER_PROFILES,true));
            sManWrap.salesVPName = getSalesManager(usr,SALES_VP_PROFILES,false);
            sManWrap.salesVPActive = Boolean.valueOf(getSalesManager(usr,SALES_VP_PROFILES,true));
            sManWrap.salesCSOName = getSalesManager(usr,SALES_CSO_PROFILES,false);
            sManWrap.salesCSOActive = Boolean.valueOf(getSalesManager(usr,SALES_CSO_PROFILES,true));
        }else if(SALES_MANAGER_PROFILES.contains(usrProfName)){
            sManWrap.salesManagerName = getSalesManager(usr,SALES_MANAGER_PROFILES,false);
            sManWrap.salesManagerActive = Boolean.valueOf(getSalesManager(usr,SALES_MANAGER_PROFILES,true));
            sManWrap.salesVPName = getSalesManager(usr,SALES_VP_PROFILES,false);
            sManWrap.salesVPActive = Boolean.valueOf(getSalesManager(usr,SALES_VP_PROFILES,true));
            sManWrap.salesCSOName = getSalesManager(usr,SALES_CSO_PROFILES,false);
            sManWrap.salesCSOActive = Boolean.valueOf(getSalesManager(usr,SALES_CSO_PROFILES,true));
        }else if(SALES_VP_PROFILES.contains(usrProfName)){
            sManWrap.salesVPName = getSalesManager(usr,SALES_VP_PROFILES,false);
            sManWrap.salesVPActive = Boolean.valueOf(getSalesManager(usr,SALES_VP_PROFILES,true));
            sManWrap.salesCSOName = getSalesManager(usr,SALES_CSO_PROFILES,false);
            sManWrap.salesCSOActive = Boolean.valueOf(getSalesManager(usr,SALES_CSO_PROFILES,true));
        }else if(SALES_CSO_PROFILES.contains(usrProfName)){
            sManWrap.salesCSOName = usr.Name;
        }
        return sManWrap;
    }

    public static String getSalesManager(User u,Set<String> targetProfiles, boolean isActiveCheck){
        if(isActiveCheck){
            if(targetProfiles.contains(u.Profile.Name) && u.isActive){
                return 'true';
            }else if (u.Manager != null && targetProfiles.contains(u.Manager.Profile.Name) && u.Manager.isActive) {
                return 'true';
            } else if (u.Manager?.Manager != null && targetProfiles.contains(u.Manager.Manager.Profile.Name) && u.Manager.Manager.isActive) {
                return 'true';
            } else if (u.Manager?.Manager?.Manager != null && targetProfiles.contains(u.Manager.Manager.Manager.Profile.Name) && u.Manager.Manager.Manager.isActive) {
                return 'true';
            }else{
                return 'false';
            }
        }else{
            if(targetProfiles.contains(u.Profile.Name)){
                return u.Name;
            }else if (u.Manager != null && targetProfiles.contains(u.Manager.Profile.Name)) {
                return u.Manager.Name;
            } else if (u.Manager?.Manager != null && targetProfiles.contains(u.Manager.Manager.Profile.Name)) {
                return u.Manager.Manager.Name;
            } else if (u.Manager?.Manager?.Manager != null && targetProfiles.contains(u.Manager.Manager.Manager.Profile.Name)) {
                return u.Manager.Manager.Manager.Name;
            }else{
                return null;
            }
        }
    }


    //v1.2 MS
    public class RoleHierarchy {
        public Id salesManager;
        public Id headOfSales;
        public Id cso;
    }

    public static RoleHierarchy getHierarchy(User u) {
        RoleHierarchy r = new RoleHierarchy();
        String profileName = u.Profile.Name;
    
        /*if (SALES_EXECUTIVE_PROFILES.contains(profileName)) {
            r.salesManager = getUser(u, SALES_MANAGER_PROFILES);
            r.headOfSales  = getUser(u, SALES_VP_PROFILES);
        } 
        else if (SALES_MANAGER_PROFILES.contains(profileName)) {
            r.salesManager = u.Id;
            r.headOfSales  = getUser(u, SALES_VP_PROFILES);
        } 
        else if (SALES_VP_PROFILES.contains(profileName)) {
            r.headOfSales  = u.Id;
        }
        else if(SALES_CSO_PROFILES.contains(profileName)){
            r.cso = u.Id;
        }
    
        if (u.Catogory__c == 'Indirect Sales') {
            r.cso = getUser(u, SALES_CSO_PROFILES);
        }*/

        r.salesManager = getUser(u, SALES_MANAGER_PROFILES);
        r.headOfSales  = getUser(u, SALES_VP_PROFILES);
        r.cso = getUser(u, SALES_CSO_PROFILES);
    
        return r;
    }
    
    

    public static Id getUser(User u, Set<String> targetProfiles) {

        if(u.IsActive && targetProfiles.contains(u.Profile.Name)) {
            return u.Id;
        } else if (u.Manager != null && u.Manager.IsActive && targetProfiles.contains(u.Manager.Profile.Name)) {
            return u.Manager.Id;
        } else if (u.Manager?.Manager != null && u.Manager.Manager.IsActive && targetProfiles.contains(u.Manager.Manager.Profile.Name)) {
            return u.Manager.Manager.Id;
        } else if (u.Manager?.Manager?.Manager != null && u.Manager.Manager.Manager.IsActive && targetProfiles.contains(u.Manager.Manager.Manager.Profile.Name)) {
            return u.Manager.Manager.Manager.Id;
        }

        return null;
    }

    public static final String USER_HIERARCHY_QUERY =   'SELECT Id, Name, isActive, Catogory__c, Profile.Name, ' +
                                                        'Manager.Id, Manager.IsActive, Manager.Profile.Name,Department_Division__c, ' +
                                                        'Manager.Manager.Id, Manager.Manager.Profile.Name, Manager.Manager.IsActive, ' +
                                                        'Manager.Manager.Manager.Id, Manager.Manager.Manager.Profile.Name, Manager.Manager.Manager.IsActive ' +
                                                        'FROM User WHERE Id IN :userIds';
}