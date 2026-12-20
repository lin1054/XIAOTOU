
local ffi = require("ffi")
ffi.cdef([[
    int _access(const char *filename, int mode);
    int remove(char * filename);

    typedef struct { 
        char *fpos; 
        void *base; 
        unsigned short handle; 
        short flags; 
        short unget; 
        unsigned long alloc; 
        unsigned short buffincrement; 
    } FILE; 
    
    FILE *fopen(const char *filename, const char *mode); 
    int fprintf(FILE *stream, const char *format, ...); 
    int fclose(FILE *stream); 

]])
return function(Plugins)
  function Plugins.is_file_exist(path)
    path = Plugins.unicode.u2a(path)
    
    return ffi._access(path, 0) == 0
  end
  
  function Plugins.remove_file(path)
    path = Plugins.unicode.u2a(path)
    return ffi.remove(path)
  end
  
  function Plugins.fopen(path, mode)
    return ffi.fopen(Plugins.unicode.u2a(path), mode)
  end
  
  function Plugins.fprintf(file, content, ...)
    return ffi.fprintf(file, content, ...)
  end
  
  function Plugins.fclose(file)
    return ffi.fclose(file)
  end
  
  return true
end
