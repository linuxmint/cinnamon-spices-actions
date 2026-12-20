SUDOEDIT
‾‾‾‾‾‾‾‾
Opens a file owned by root, with Xed in a clean way.

DESCRIPTION
‾‾‾‾‾‾‾‾‾‾‾
This is an action to use Xed, the default text editor of Cinnamon, 
to open and modify a file owned by root (ie: /etc/hosts), asking
the password for autorisation.

Using terminal to sudo xed, can do the job, but is not a recommanded
way, because possible issues with context files.

Terminal command sudoedit is fine but, you must know how to use the
terminal editor.

The method used here opens the file with the proper prefix «admin//»
then xed will open a copy in user's context, and replace the 
root-owned when saving.


WARNING !!!
‾‾‾‾‾‾‾‾‾‾‾
Of course you must know what you are doing, as those files are
protected to prevent breaking your system.


DEPENDENCIES
‾‾‾‾‾‾‾‾‾‾‾‾
The following programs must be installed and available:
* `bash` for scripting the command
* `xed`  the text editor
