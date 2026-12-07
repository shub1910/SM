@IsTest
public class TriggerContextTest {

    @IsTest
    static void testIsRunningBatchProcessFlag() {
        
        System.assertEquals(
            false,
            TriggerContext.isRunningBatchProcess,
            'Default value should be false'
        );

        TriggerContext.isRunningBatchProcess = true;

        System.assertEquals(
            true,
            TriggerContext.isRunningBatchProcess,
            'Value should be true after setting'
        );

        TriggerContext.isRunningBatchProcess = false;

        System.assertEquals(
            false,
            TriggerContext.isRunningBatchProcess,
            'Value should be reset to false'
        );
    }
}