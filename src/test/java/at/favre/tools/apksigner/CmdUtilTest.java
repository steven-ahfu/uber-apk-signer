package at.favre.tools.apksigner;

import at.favre.tools.apksigner.util.CmdUtil;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

public class CmdUtilTest {

    @Test
    public void testCanRunCommand() throws Exception {
        assertFalse(CmdUtil.canRunCmd(new String[]{"Thisadhpiwadahdjsahduhduwaheuawez27371236"}), "should not be able to run random");
        assertTrue(CmdUtil.canRunCmd(new String[]{"java", "-version"}), "should be able to run cmd 'java -version'");
    }
}
