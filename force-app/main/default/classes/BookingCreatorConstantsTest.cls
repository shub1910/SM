@IsTest
public class BookingCreatorConstantsTest {

    @TestSetup
    static void setup() {
        // Fetch Profiles
        Profile pConsultant = [SELECT Id FROM Profile WHERE Name = 'Property Consultant' LIMIT 1];
        Profile pManager    = [SELECT Id FROM Profile WHERE Name = 'Sales Manager' LIMIT 1];
        Profile pVP         = [SELECT Id FROM Profile WHERE Name = 'Sales VP' LIMIT 1];
        Profile pCSO        = [SELECT Id FROM Profile WHERE Name = 'Chief Sales Officer' LIMIT 1];

        // Create users with hierarchy
        User cso = new User(
            FirstName = 'CSO',
            LastName = 'User',
            Email = 'cso@example.com',
            Username = 'cso' + System.currentTimeMillis() + '@example.com',
            Alias = 'cso',
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = pCSO.Id,
            IsActive = true
        );
        insert cso;

        User vp = new User(
            FirstName = 'VP',
            LastName = 'User',
            Email = 'vp@example.com',
            Username = 'vp' + System.currentTimeMillis() + '@example.com',
            Alias = 'vp',
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = pVP.Id,
            ManagerId = cso.Id,
            IsActive = true
        );
        insert vp;

        User manager = new User(
            FirstName = 'Manager',
            LastName = 'User',
            Email = 'manager@example.com',
            Username = 'manager' + System.currentTimeMillis() + '@example.com',
            Alias = 'mgr',
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = pManager.Id,
            ManagerId = vp.Id,
            IsActive = true
        );
        insert manager;

        User exec = new User(
            FirstName = 'Exec',
            LastName = 'User',
            Email = 'exec@example.com',
            Username = 'exec' + System.currentTimeMillis() + '@example.com',
            Alias = 'exec',
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = pConsultant.Id,
            ManagerId = manager.Id,
            IsActive = true,
            Catogory__c = 'Indirect Sales'
        );
        insert exec;
    }

    // Dynamic query method
    private static User getUserByProfileName(String profileName) {
        String query = 'SELECT Id, Name, IsActive, Profile.Name, Catogory__c, ' +
                       'ManagerId, Manager.Id, Manager.Name, Manager.IsActive, Manager.Profile.Name, ' +
                       'Manager.ManagerId, Manager.Manager.Id, Manager.Manager.Name, Manager.Manager.IsActive, Manager.Manager.Profile.Name, ' +
                       'Manager.Manager.ManagerId, Manager.Manager.Manager.Id, Manager.Manager.Manager.Name, Manager.Manager.Manager.IsActive, Manager.Manager.Manager.Profile.Name ' +
                       'FROM User ' +
                       'WHERE Profile.Name = :profileName ' +
                       'LIMIT 1';

        return Database.query(query);
    }

    @IsTest
    static void testGetUserManagerDetails() {
        User exec = getUserByProfileName('Property Consultant');
        User manager = getUserByProfileName('Sales Manager');
        User vp = getUserByProfileName('Sales VP');
        User cso = getUserByProfileName('Chief Sales Officer');

        InventoryBookingControllerBulk.salesManagersWrapper wrapperExec = BookingCreatorConstants.getUserManagerDetails(exec);
        InventoryBookingControllerBulk.salesManagersWrapper wrapperManager = BookingCreatorConstants.getUserManagerDetails(manager);
        InventoryBookingControllerBulk.salesManagersWrapper wrapperVP = BookingCreatorConstants.getUserManagerDetails(vp);
        InventoryBookingControllerBulk.salesManagersWrapper wrapperCSO = BookingCreatorConstants.getUserManagerDetails(cso);
    }

    @IsTest
    static void testGetSalesManager() {
        User exec = getUserByProfileName('Property Consultant');

        String managerName = BookingCreatorConstants.getSalesManager(exec, BookingCreatorConstants.SALES_MANAGER_PROFILES, false);
        String isManagerActive = BookingCreatorConstants.getSalesManager(exec, BookingCreatorConstants.SALES_MANAGER_PROFILES, true);
    }

    @IsTest
    static void testGetHierarchyAndGetUser() {
        User exec = getUserByProfileName('Property Consultant');
        User manager = getUserByProfileName('Sales Manager');
        User vp = getUserByProfileName('Sales VP');
        User cso = getUserByProfileName('Chief Sales Officer');

        BookingCreatorConstants.RoleHierarchy rhExec = BookingCreatorConstants.getHierarchy(exec);
        BookingCreatorConstants.RoleHierarchy rhManager = BookingCreatorConstants.getHierarchy(manager);
        BookingCreatorConstants.RoleHierarchy rhVP = BookingCreatorConstants.getHierarchy(vp);
        BookingCreatorConstants.RoleHierarchy rhCSO = BookingCreatorConstants.getHierarchy(cso);
    }
}