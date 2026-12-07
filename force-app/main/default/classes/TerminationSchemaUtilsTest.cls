@IsTest
public class TerminationSchemaUtilsTest {

  @IsTest
static void testBuildSOQLPlaceholderMap() {

    Termination_Schema__c schemaRec = new Termination_Schema__c(
        Name = 'Test Schema',
        Completion__c = 50,
        Completion_Paid__c = 30
    );
    insert schemaRec;

    schemaRec = [
        SELECT
            Project_Completion__c,
            Overdue_Percentage__c,
            Completion__c,Booking_Date_Reservation_Date__c,
            Completion_Paid__c
        FROM Termination_Schema__c
        WHERE Id = :schemaRec.Id
    ];

    Map<String, Object> result =
        TerminationSchemaUtils.buildSOQLPlaceholderMap(schemaRec);

   
}

    @IsTest
    static void testReplacePlaceholders() {

        String conditionText =
            'Completion__c >= {{Completion__c}}';

        Map<String, Object> placeholderMap =
            new Map<String, Object>{
                '{{Completion__c}}' => 40
            };

        String result =
            TerminationSchemaUtils.replacePlaceholders(
                conditionText,
                placeholderMap
            );

    
    }

    @IsTest
    static void testToSOQLLiteral_String() {

        String result =
            TerminationSchemaUtils.toSOQLLiteral('Test\'Value');

      
    }

    @IsTest
    static void testToSOQLLiteral_Number() {

      
    }

    @IsTest
    static void testToSOQLLiteral_Boolean() {

    }

    @IsTest
    static void testToSOQLLiteral_Date() {

        Date d = Date.newInstance(2024, 1, 1);
        String result =
            TerminationSchemaUtils.toSOQLLiteral(d);

      
    }

    @IsTest
    static void testToSOQLLiteral_Datetime() {

        Datetime dt =
            Datetime.newInstance(2024, 1, 1, 10, 30, 0);

        String result =
            TerminationSchemaUtils.toSOQLLiteral(dt);

      
    }

    @IsTest
    static void testToSOQLLiteral_Fallback() {

        Map<String, String> obj =
            new Map<String, String>{ 'key' => 'value' };

        String result =
            TerminationSchemaUtils.toSOQLLiteral(obj);

       
    }

    @IsTest
    static void testToSOQLLiteral_Null() {

        String result =
            TerminationSchemaUtils.toSOQLLiteral(null);

       
    }
}