package at.favre.tools.apksigner.util;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;

import java.io.File;

import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

public class FileUtilTest {
    @TempDir
    public File temporaryFolder;
    private File file;

    @BeforeEach
    public void setUp() throws Exception {
        file = new File(temporaryFolder, "testfile.tmp");
        assertTrue(file.createNewFile());
    }

    @Test
    public void createChecksum() throws Exception {
        String s = FileUtil.createChecksum(file, "SHA-256");
        assertNotNull(s);
        assertTrue(s.length() % 2 == 0);
        assertTrue(s.length() > 0);
    }

}
