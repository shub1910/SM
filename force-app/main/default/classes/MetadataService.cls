public class MetadataService {
    
    private static MetadataService instance;
    
    private MetadataService() {
    }
    
    public static MetadataService getInstance() { 
        if(instance == null) {
            instance = new MetadataService();
        }
        return instance;
    }
    
    public IntegrationDetails__mdt getIntegrationDetails(string developerName){
        return IntegrationDetails__mdt.getInstance(developerName); 
    }
   
    public AppSetting__mdt getAppSettingTextValue(string developerName){
        return AppSetting__mdt.getInstance(developerName); 
    }
}