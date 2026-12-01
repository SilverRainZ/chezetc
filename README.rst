=======
CHEZETC
=======

Extending chezmoi_ to manage files under ``/etc`` and other root-owned
directories.

:Source code:   https://github.com/SilverRainZ/chezetc.git
:Documentation: https://silverrainz.me/chezetc

.. _chezmoi: https://www.chezmoi.io

Features
========

Chezetc enhances chezmoi, transforming it from a ``$HOME`` manager into a tool
that can seamlessly:

- Manage files in ``/etc`` and other directories owned by root.
- Manage multiple chezmoi repositories without manually specifying
  ``--config <PATH>``.

  .. note::

     This is particularly useful when managing files across different hosts,
     avoiding over-reliance on chezmoi's `templating`_ feature.

     .. _templating: https://chezmoi.io/user-guide/templating/

As chezetc is a wrapper around chezmoi, its usage is identical. Refer to the
Usage_ section for details.

Installation
============

Users can install chezetc from the following repositories:

.. image:: https://repology.org/badge/vertical-allrepos/chezetc.svg?columns=3
   :target: https://repology.org/project/chezetc/versions

For other distributions, ensure the following dependencies are installed:

- chezmoi
- sudo (must be properly configured; see `Sudo Configuration`_)
- coreutils
- bash
- gettext (provides ``envsubst``)

User template data can be provided via ``~/.config/chezetc/chezetc.toml``,
which is passed to chezmoi as ``--override-data-file``.

Then, clone the repository::

   $ git clone https://github.com/SilverRainZ/chezetc.git ~/.chezetc

Finally, add ``~/.chezetc`` to your ``$PATH``.

.. _Chezmoi Configuration: https://www.chezmoi.io/reference/configuration-file/
.. _Sudo Configuration: https://wiki.archlinux.org/title/Sudo#Configuration

Usage
=====

After installing dependencies and adding ``~/.chezetc`` to your ``$PATH``,
you can start managing your ``/etc`` files::

1. Initialize a new chezetc repository::

      $ chezetc init

   This is a one-time setup, and will create a new Git repository in
   ``~/.local/share/chezetc`` where chezmoi will store its source files.

2. Manage your first file with chezmoi, for example, your nginx config file::

      $ chezetc add /etc/nginx/nginx.conf

   This will copy ``/etc/nginx/nginx.conf`` to ``~/.local/share/chezetc/nginx/nginx.conf``.

3. Edit the source file in your repository::

      $ chezetc edit ~/.local/share/chezetc/nginx/nginx.conf

   Or::

      $ chezetc edit /etc/nginx/nginx.conf

   This will open the corrsponding file in your ``$EDITOR``. Make some changes
   and save the file.

4. See what changes chezetc will apply::

   $ chezetc diff

5. Apply the changes (this will require sudo password)::

   $ chezetc -v apply

This workflow is the same as chezmoi, but it securely handles sudo permissions
to modify system files. See `Quick Start of chezmoi`_ guide for more details.

.. _Quick Start of chezmoi: https://www.chezmoi.io/quick-start/

Key Differences with Chezmoi
----------------------------

- The chezetc CLI tool usage is identical to chezmoi; all flags are forwarded::

     $ chezetc --help
     Manage your dotfiles across multiple diverse machines, securely

     Usage:
       chezmoi [command]

     ...

  However, **DO NOT** pass flags such as ``--config``, ``--cache``, etc.,
  to chezetc. Refer to the end of the `chezetc script`_ for a list of denied flags.

- User template data is read from ``~/.config/chezetc/chezetc.toml`` (if the
  file exists) and passed to chezmoi as ``--override-data-file``. Only
  **TOML** format is supported. It supplies template variables and does not
  override chezetc's own chezmoi configuration.

- By default, chezetc manages ``/etc`` and stores the source files in
  ``~/.local/share/chezetc``, user can customize them via ``$ETC_DST`` and
  ``$ETC_SRC``, see `Configuration`_ for more details.

- The `chezmoi.toml template`_ is rendered by chezetc into the wrapped
  chezmoi instance's configuration.
  See `Configuration`_ for configuring chezetc itself.

.. _chezetc script: ./chezetc
.. _chezmoi.toml template: ./chezmoi.toml

Configuration
=============

chezetc can be customized by setting environment variables:

``$ETC_SRC``
   :default: ``'~/.local/share/chezetc'``

   Overrides chezmoi's ``sourceDir`` configuration. Customize the source
   directory by setting this variable.

``$ETC_DST``
   :default: ``'/etc'``

   Overrides chezmoi's ``destDir`` configuration. Customize the target
   directory by setting this variable.

``$ETC_CFG``
   :default: ``'~/.config/chezetc/chezetc.toml'``

   Path to optional user template data. If the file exists, it is passed to
   chezmoi as ``--override-data-file``. It does not change chezetc's own
   configuration file path.

   Keys must be at the **top level** of the file. Do not wrap them in a
   ``[data]`` table, or they will be exposed as ``.data.*`` instead of
   top-level template variables.

``$ETC_EXTRA_TOPLEVEL``
   Raw TOML **top-level lines** injected into the generated chezmoi config,
   before the first table (for example ``encryption = "age"``). Unset means no
   injection.

``$ETC_EXTRA_TABLES``
   Raw TOML **table sections** injected at the end of the generated chezmoi
   config (for example ``[git]`` / ``[age]``). Unset means no injection.
   Boolean values must be explicit ``true``/``false``; an empty value makes the
   whole config invalid.

   Both variables are substituted verbatim by ``envsubst``, so only set them
   from trusted sources.

``$ETC_MODE``
   :default: ``'CHEZMOI'``
   :choice: ``['CHEZMOI', 'BASH_COMPLETION', 'ZSH_COMPLETION', 'VERSION']``

   Different modes affect the operating behavior of chezetc:

   :``CHEZMOI``: Run as chezmoi wrapper, this is the default behavior
   :``BASH_COMPLETION``: Print bash shell completion code,
                         see `Shell Completion`_ for more details
   :``ZSH_COMPLETION``: Print Z shell completion code,
                        see `Shell Completion`_ for more details
   :``VERSION``: Print the chezetc version and exit

``$ETC_APP``
   :default: ``'chezetc'``

   The ID of the chezetc application.

   You can create a new, independent instance by setting a different value.
   This is ideal for managing files on a different host or in a different
   root-owned directory.

   See also `Per-Host Configuration Management`_.

``$EDITOR``
   Overrides chezmoi's ``edit.command`` configuration. Customize the
   preferred editor by setting this variable.

Tips
====

Shell Completion
----------------

chezetc reuses the `Shell Completion of Chezmoi`_, so make sure your have
it properly configured first.

Bash:
   Generate completion code::

      $ mkdir -p ~/.bash_completions/
      $ ETC_MODE=BASH_COMPLETION chezetc > ~/.bash_completions/chezetc

   Source the generated file in your ``.bashrc``::

      source ~/.bash_completions/chezetc

Z shell
   Generate completion code::

      $ mkdir -p ~/.zsh/completions/
      $ ETC_MODE=ZSH_COMPLETION chezetc > ~/.zsh/completions/_chezetc

   Add the path to ``$fpath`` in your ``.zshrc``, note that the statement
   **MUST** be placed before ``compinit``::

      fpath=(~/.zsh/completions $fpath)

.. _Shell Completion of Chezmoi: https://www.chezmoi.io/reference/commands/completion/

Per-Host Configuration Management
---------------------------------

Create a script (``~/bin/chezetc-host``), which demonstrates how to manage a
distinct set of files in ``/etc`` for each host, stored in a Git repository::

   #!/bin/bash

   export ETC_APP=$0
   export ETC_SRC="$HOME/git/etcfiles/$HOST"
   exec chezetc "$@"

Make it executable::

   $ chmod +x ~/bin/chezetc-host

Initialize and use the new instance::

   chezetc-host init
   chezetc-host add /etc/nginx/nginx.conf

The source file will be created in
``~/git/etcfiles/YOUR-HOSTNAME/nginx/nginx.conf``

Acknowledgements
================

- Thanks to `@twpayne`_ and all chezmoi developers for creating such a powerful tool.
- Chezetc is heavily inspired by `Discussion #1510`_.

.. _@twpayne: https://github.com/twpayne
.. _Discussion #1510: https://github.com/twpayne/chezmoi/discussions/1510

License
=======

Copyright (c) 2025 `Shengyu Zhang`_

Like chezmoi, chezetc is released under the MIT license.

.. _Shengyu Zhang: https://silverrainz.me
